import AppKit

// GPU icon options for Baro's menu (2026-12-05): the GPU row drawn the way MenuRowView draws it
// (copied from Sources/Baro/UI/MenuRowView.swift), once per candidate icon, dark and light.
// B, C and D are drawn here by hand (Apple has no graphics-card symbol); the rest are SF Symbols.
// Usage: swift draw_gpu_options.swift <folder>   → options-dark.png, options-light.png

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                  blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
    }
}

/// Baro's colours (Sources/Baro/UI/Palette.swift): the blue of the bars and icons, the bar's track.
enum Palette {
    static let accent = dynamic(light: 0x257de0, dark: 0x338ced)
    static let track = dynamic(light: 0xcfe0f7, dark: 0x2b3f5c)
    static func dynamic(light: UInt32, dark: UInt32) -> NSColor {
        NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(hex: dark) : NSColor(hex: light) }
    }
}

// MARK: - Hand-drawn icons, sized like the SF Symbols beside them (15 pt, regular weight)

private func stroke(_ a: NSPoint, _ b: NSPoint, width: CGFloat = 1.3) {
    let path = NSBezierPath()
    path.move(to: a)
    path.line(to: b)
    path.lineWidth = width
    path.lineCapStyle = .round
    path.stroke()
}

/// A graphics card seen from the side: the metal bracket on the left, the card with one or two
/// fans, and the connector along the bottom.
func graphicsCard(fans: Int, colour: NSColor) -> NSImage {
    NSImage(size: NSSize(width: 21, height: 15), flipped: true) { _ in
        colour.setStroke()
        colour.setFill()
        stroke(NSPoint(x: 1, y: 0.8), NSPoint(x: 1, y: 14))                            // bracket
        let body = NSBezierPath(roundedRect: NSRect(x: 3.2, y: 1.5, width: 16.8, height: 9.5), xRadius: 2, yRadius: 2)
        body.lineWidth = 1.3
        body.stroke()
        let centres: [CGFloat] = fans == 2 ? [8.4, 14.8] : [13.6]
        let r: CGFloat = fans == 2 ? 2.55 : 3.0
        for x in centres {
            let fan = NSBezierPath(ovalIn: NSRect(x: x - r, y: 6.25 - r, width: 2 * r, height: 2 * r))
            fan.lineWidth = 1.15
            fan.stroke()
            NSBezierPath(ovalIn: NSRect(x: x - 0.85, y: 5.4, width: 1.7, height: 1.7)).fill()   // hub
        }
        if fans == 1 {                                                                    // vents
            stroke(NSPoint(x: 6.2, y: 4.6), NSPoint(x: 6.2, y: 7.9))
            stroke(NSPoint(x: 8.4, y: 4.6), NSPoint(x: 8.4, y: 7.9))
        }
        stroke(NSPoint(x: 6, y: 13.2), NSPoint(x: 11.6, y: 13.2))                         // connector
        stroke(NSPoint(x: 13.2, y: 13.2), NSPoint(x: 17.4, y: 13.2))
        return true
    }
}

/// A chip like the CPU's, but filled with a grid of small cores: on Apple Silicon the GPU is
/// part of the same chip, made of many small cores.
func coreChip(colour: NSColor) -> NSImage {
    NSImage(size: NSSize(width: 17, height: 17), flipped: true) { _ in
        colour.setStroke()
        colour.setFill()
        let body = NSBezierPath(roundedRect: NSRect(x: 2.6, y: 2.6, width: 11.8, height: 11.8), xRadius: 2.2, yRadius: 2.2)
        body.lineWidth = 1.3
        body.stroke()
        for p: CGFloat in [5.5, 8.5, 11.5] {                                              // pins
            stroke(NSPoint(x: p, y: 0.6), NSPoint(x: p, y: 2.4), width: 1.1)
            stroke(NSPoint(x: p, y: 14.6), NSPoint(x: p, y: 16.4), width: 1.1)
            stroke(NSPoint(x: 0.6, y: p), NSPoint(x: 2.4, y: p), width: 1.1)
            stroke(NSPoint(x: 14.6, y: p), NSPoint(x: 16.4, y: p), width: 1.1)
        }
        for gx: CGFloat in [5.6, 8.5, 11.4] {                                             // cores
            for gy: CGFloat in [5.6, 8.5, 11.4] {
                NSBezierPath(roundedRect: NSRect(x: gx - 1, y: gy - 1, width: 2, height: 2), xRadius: 0.4, yRadius: 0.4).fill()
            }
        }
        return true
    }
}

// MARK: - The options

enum Icon {
    case symbol(String)
    case drawn((NSColor) -> NSImage)
}

let options: [(letter: String, name: String, icon: Icon)] = [
    ("A", "Cube (today)", .symbol("cube")),
    ("B", "Graphics card, two fans *", .drawn { graphicsCard(fans: 2, colour: $0) }),
    ("C", "Graphics card, one fan *", .drawn { graphicsCard(fans: 1, colour: $0) }),
    ("D", "Chip made of many cores *", .drawn { coreChip(colour: $0) }),
    ("E", "Grid of cores", .symbol("square.grid.3x3")),
    ("F", "Screen with a sparkle", .symbol("sparkles.tv")),
    ("G", "Game controller", .symbol("gamecontroller")),
    ("H", "Stacked layers", .symbol("square.3.layers.3d")),
    ("I", "Pyramid", .symbol("pyramid")),
    ("J", "The letters 3D", .symbol("view.3d")),
    ("K", "Paint palette", .symbol("paintpalette")),
    ("L", "Picture", .symbol("photo")),
]

// MARK: - One GPU row, as MenuRowView draws it (not highlighted)

func drawRow(icon: Icon, width: CGFloat) {
    let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
    let right = width - 14
    var left: CGFloat = 14
    let image: NSImage?
    switch icon {
    case .symbol(let name):
        let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
            .applying(NSImage.SymbolConfiguration(paletteColors: [Palette.accent]))
        image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config)
    case .drawn(let make):
        image = make(Palette.accent)
    }
    if let image {
        let size = image.size
        let rect = NSRect(x: (left + (22 - size.width) / 2).rounded(), y: (20 - size.height / 2).rounded(),
                          width: size.width, height: size.height)
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
    left += 22 + 8

    let chevron = NSBezierPath()
    chevron.move(to: NSPoint(x: right - 5, y: 9))
    chevron.line(to: NSPoint(x: right, y: 14))
    chevron.line(to: NSPoint(x: right - 5, y: 19))
    chevron.lineWidth = 1.6
    chevron.lineCapStyle = .round
    chevron.lineJoinStyle = .round
    ink2.setStroke()
    chevron.stroke()

    let value = NSAttributedString(string: "26%", attributes: [
        .font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold), .foregroundColor: ink])
    let valueX = right - 13 - value.size().width
    value.draw(at: NSPoint(x: valueX, y: 6))
    NSAttributedString(string: "GPU", attributes: [
        .font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: ink]).draw(at: NSPoint(x: left, y: 6))
    NSAttributedString(string: "43° · 1.1 GB in use", attributes: [
        .font: NSFont.systemFont(ofSize: 11), .foregroundColor: ink2]).draw(at: NSPoint(x: left + 42, y: 8))

    let track = NSRect(x: left, y: 30, width: right - left, height: 4)
    Palette.track.setFill()
    NSBezierPath(roundedRect: track, xRadius: 2, yRadius: 2).fill()
    Palette.accent.setFill()
    NSBezierPath(roundedRect: NSRect(x: track.minX, y: track.minY, width: track.width * 0.26, height: 4), xRadius: 2, yRadius: 2).fill()
}

// MARK: - The sheet: two columns of options, each a piece of menu with its letter above

let rowWidth: CGFloat = 320, rowHeight: CGFloat = 42, columns = 2
let margin: CGFloat = 24, gapX: CGFloat = 24, labelHeight: CGFloat = 22, tileHeight = rowHeight + 10, gapY: CGFloat = 16
let titleHeight: CGFloat = 58
let rows = (options.count + columns - 1) / columns
let sheet = NSSize(width: margin * 2 + CGFloat(columns) * rowWidth + CGFloat(columns - 1) * gapX,
                   height: titleHeight + CGFloat(rows) * (labelHeight + tileHeight + gapY) + margin)

func render(dark: Bool, to path: String) {
    let scale: CGFloat = 2
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(sheet.width * scale), pixelsHigh: Int(sheet.height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = sheet
    let bitmap = NSGraphicsContext(bitmapImageRep: rep)!
    let cg = bitmap.cgContext
    cg.translateBy(x: 0, y: sheet.height)   // draw top-down, like the app's flipped views
    cg.scaleBy(x: 1, y: -1)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
    NSAppearance(named: dark ? .darkAqua : .aqua)!.performAsCurrentDrawingAppearance {
        NSColor(hex: dark ? 0x0e0e10 : 0xd6d6db).setFill()
        NSRect(origin: .zero, size: sheet).fill()
        NSAttributedString(string: "GPU icon: which one?", attributes: [
            .font: NSFont.systemFont(ofSize: 17, weight: .semibold), .foregroundColor: NSColor.labelColor,
        ]).draw(at: NSPoint(x: margin, y: 16))
        NSAttributedString(string: "Each is the GPU row as Baro draws it. * drawn for Baro; the others are Apple's own icons.",
                           attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor])
            .draw(at: NSPoint(x: margin, y: 38))
        for (index, option) in options.enumerated() {
            let x = margin + CGFloat(index % columns) * (rowWidth + gapX)
            let y = titleHeight + CGFloat(index / columns) * (labelHeight + tileHeight + gapY)
            let label = NSMutableAttributedString(string: option.letter + "   ", attributes: [
                .font: NSFont.systemFont(ofSize: 13, weight: .bold), .foregroundColor: NSColor.labelColor])
            label.append(NSAttributedString(string: option.name, attributes: [
                .font: NSFont.systemFont(ofSize: 12), .foregroundColor: NSColor.secondaryLabelColor]))
            label.draw(at: NSPoint(x: x + 4, y: y + 2))
            let tile = NSRect(x: x, y: y + labelHeight, width: rowWidth, height: tileHeight)
            NSColor(hex: dark ? 0x1c1c1e : 0xebebee).setFill()
            NSBezierPath(roundedRect: tile, xRadius: 10, yRadius: 10).fill()
            NSGraphicsContext.saveGraphicsState()
            let move = NSAffineTransform()
            move.translateX(by: tile.minX, yBy: tile.minY + 5)
            move.concat()
            drawRow(icon: option.icon, width: rowWidth)
            NSGraphicsContext.restoreGraphicsState()
        }
    }
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let folder = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
render(dark: true, to: "\(folder)/options-dark.png")
render(dark: false, to: "\(folder)/options-light.png")
print("Wrote options-dark.png and options-light.png to \(folder)")
