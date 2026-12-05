import AppKit

// Colour options for the core-bars menu bar icon (style D), 2026-12-05. The owner noticed the
// bars are always one colour, orange: every bar takes the CPU temperature's colour, orange from
// 60°C, and an M5 Pro sits at 60–68°C in normal use. Each option is drawn as IconRenderer draws
// the icon (18 bars: 6 Super, then 12 Performance; 2-pt bars, 1-pt gaps, 3-pt gap between
// groups, 16 pt tall), three times larger, in normal use and in heavy work.
// Usage: swift draw_core_bar_options.swift <folder>   → options.png

func hex(_ value: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat((value >> 16) & 0xff) / 255, green: CGFloat((value >> 8) & 0xff) / 255,
            blue: CGFloat(value & 0xff) / 255, alpha: 1)
}

/// Baro's colours (Sources/Baro/UI/Palette.swift).
struct Colours {
    let blue, track: NSColor
    let amber = hex(0xfbb315), red = hex(0xdc3c3d)
    static let dark = Colours(blue: hex(0x338ced), track: hex(0x2b3f5c))
    static let light = Colours(blue: hex(0x257de0), track: hex(0xcfe0f7))
}

struct Situation {
    let title: String
    let celsius: Double
    let groups: [[Double]]
}

let normal = Situation(title: "Normal use, 65°C", celsius: 65, groups: [
    [0.12, 0.30, 0.05, 0.62, 0.20, 0.08],
    [0.02, 0.05, 0.74, 0.03, 0.40, 0.20, 0.05, 0.08, 0.02, 0.55, 0.10, 0.03],
])
let heavy = Situation(title: "Heavy work, 92°C", celsius: 92, groups: [
    [0.95, 0.88, 0.97, 0.91, 0.76, 0.93],
    [0.82, 0.90, 0.64, 0.95, 0.71, 0.86, 0.92, 0.58, 0.88, 0.97, 0.69, 0.80],
])

struct Rule {
    let letter, name, note: String
    /// The colour of one bar: from the temperature, or from that core's own use.
    let colour: (_ use: Double, _ celsius: Double, _ c: Colours) -> NSColor
}

let rules = [
    Rule(letter: "A", name: "Today: the CPU's temperature",
         note: "Every bar one colour. Orange from 60°C, red from 80°C: your Mac is usually 60–68°C.",
         colour: { _, t, c in t >= 80 ? c.red : t >= 60 ? c.amber : c.blue }),
    Rule(letter: "B", name: "Temperature, limits for Apple chips",
         note: "Every bar one colour. Blue until 80°C, orange from 80°C, red from 95°C.",
         colour: { _, t, c in t >= 95 ? c.red : t >= 80 ? c.amber : c.blue }),
    Rule(letter: "C", name: "Each core's own work",
         note: "Each bar its own colour: orange from 70% busy, red from 90%, like the moving graph.",
         colour: { use, _, c in use >= 0.9 ? c.red : use >= 0.7 ? c.amber : c.blue }),
]

/// The icon at `scale`, its top-left corner at `origin` (flipped context: y grows downward).
func drawIcon(_ situation: Situation, rule: Rule, colours: Colours, origin: NSPoint, scale s: CGFloat) {
    let barWidth = 2 * s, gap = 1 * s, groupGap = 3 * s, height = 16 * s
    var x = origin.x
    for (index, group) in situation.groups.enumerated() {
        if index > 0 { x += groupGap - gap }
        for use in group {
            colours.track.setFill()
            NSBezierPath(roundedRect: NSRect(x: x, y: origin.y, width: barWidth, height: height), xRadius: 0.5 * s, yRadius: 0.5 * s).fill()
            let filled = CGFloat(max(1, Int((min(1, max(0, use)) * 16).rounded()))) * s
            rule.colour(use, situation.celsius, colours).setFill()
            NSBezierPath(roundedRect: NSRect(x: x, y: origin.y + height - filled, width: barWidth, height: filled),
                         xRadius: 0.5 * s, yRadius: 0.5 * s).fill()
            x += barWidth + gap
        }
    }
}

func text(_ string: String, at point: NSPoint, size: CGFloat, weight: NSFont.Weight = .regular, colour: NSColor = hex(0x1d1d1f)) {
    NSAttributedString(string: string, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: colour])
        .draw(at: point)
}

// Sheet: a title, then one row per rule; per situation a dark and a light menu bar strip.
let scale: CGFloat = 3
let iconWidth = (18 * 3 - 1 + 2) * scale, stripHeight: CGFloat = 16 * scale + 20
let labelWidth: CGFloat = 300, columnWidth = iconWidth + 40, rowHeight = stripHeight * 2 + 30
let sheet = NSSize(width: 32 + labelWidth + 2 * columnWidth + 16, height: 96 + CGFloat(rules.count) * rowHeight + 16)

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(sheet.width * 2), pixelsHigh: Int(sheet.height * 2),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = sheet
let cg = NSGraphicsContext(bitmapImageRep: rep)!.cgContext
cg.translateBy(x: 0, y: sheet.height)
cg.scaleBy(x: 1, y: -1)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
NSAppearance(named: .aqua)!.performAsCurrentDrawingAppearance {
    hex(0xf5f5f7).setFill()
    NSRect(origin: .zero, size: sheet).fill()
    text("Core bars icon: which colours?", at: NSPoint(x: 32, y: 18), size: 19, weight: .semibold)
    text("Drawn three times larger than in the menu bar, on a dark and a light menu bar.", at: NSPoint(x: 32, y: 44), size: 12,
         colour: hex(0x6e6e73))
    for (column, situation) in [normal, heavy].enumerated() {
        text(situation.title, at: NSPoint(x: 32 + labelWidth + CGFloat(column) * columnWidth, y: 72), size: 13, weight: .semibold)
    }
    for (row, rule) in rules.enumerated() {
        let top = 96 + CGFloat(row) * rowHeight
        text(rule.letter, at: NSPoint(x: 32, y: top + 6), size: 22, weight: .bold)
        text(rule.name, at: NSPoint(x: 62, y: top + 10), size: 14, weight: .semibold)
        let note = NSAttributedString(string: rule.note, attributes: [.font: NSFont.systemFont(ofSize: 12), .foregroundColor: hex(0x6e6e73)])
        note.draw(with: NSRect(x: 62, y: top + 32, width: labelWidth - 50, height: 60), options: [.usesLineFragmentOrigin])
        for (column, situation) in [normal, heavy].enumerated() {
            let left = 32 + labelWidth + CGFloat(column) * columnWidth
            for (index, (background, colours)) in [(hex(0x1e1f22), Colours.dark), (hex(0xe4e6ea), Colours.light)].enumerated() {
                let strip = NSRect(x: left, y: top + CGFloat(index) * (stripHeight + 6), width: iconWidth + 20, height: stripHeight)
                background.setFill()
                NSBezierPath(roundedRect: strip, xRadius: 8, yRadius: 8).fill()
                drawIcon(situation, rule: rule, colours: colours, origin: NSPoint(x: strip.minX + 10, y: strip.minY + 10), scale: scale)
            }
        }
    }
}
NSGraphicsContext.restoreGraphicsState()
let folder = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(folder)/options.png"))
print("Wrote \(folder)/options.png")
