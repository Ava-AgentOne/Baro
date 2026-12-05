import AppKit

// Three app icon options, drawn on the macOS icon grid: a 1024 canvas, an 824-point
// rounded square in the middle. A · Dial was picked (2026-12-05) and became the app icon
// of Baro (the app was called Barometer when these were drawn); its tile was then made
// grey on request (dark grey, then lighter twice). B and C keep the deep blue-grey they were shown in.
//   swift draw_icons.swift <folder>   →  icon-A.png (the app icon), icon-B.png, icon-C.png
func hex(_ value: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((value >> 16) & 0xff) / 255, green: CGFloat((value >> 8) & 0xff) / 255,
            blue: CGFloat(value & 0xff) / 255, alpha: alpha)
}
let blue = hex(0x338ced), amber = hex(0xfbb315), red = hex(0xdc3c3d)
let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
let tileShape = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)

func canvas(_ draw: () -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

// Tile colours, top to bottom: the deep blue-grey of the first drawings, and the dark grey
// the app icon uses.
let navyTop = hex(0x2a3547), navyBottom = hex(0x0e131c)
let greyTop = hex(0x6e6e74), greyBottom = hex(0x4a4a4f)   // lightened twice on request (4a4a4f → 2a2a2e, then 5a5a5f → 38383c)

func darkTile(top: NSColor = navyTop, bottom: NSColor = navyBottom) {
    // Soft drop shadow, then the tile, lighter at the top, with a thin top highlight.
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowBlurRadius = 24
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.set()
    bottom.setFill()
    tileShape.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: top, ending: bottom)!.draw(in: tileShape, angle: -90)
    NSGraphicsContext.saveGraphicsState()
    tileShape.addClip()
    let rim = NSBezierPath(roundedRect: tile.insetBy(dx: 2, dy: 2), xRadius: 183, yRadius: 183)
    rim.lineWidth = 4
    NSColor.white.withAlphaComponent(0.10).setStroke()
    rim.stroke()
    NSGraphicsContext.restoreGraphicsState()
}

func arc(center: NSPoint, radius: CGFloat, from: CGFloat, to: CGFloat, width: CGFloat, color: NSColor) {
    // `from`/`to` are shares of the half circle, left (0) to right (1).
    let path = NSBezierPath()
    path.appendArc(withCenter: center, radius: radius, startAngle: 180 - 180 * from, endAngle: 180 - 180 * to, clockwise: true)
    path.lineWidth = width
    path.lineCapStyle = .butt
    color.setStroke()
    path.stroke()
}

func needle(center: NSPoint, length: CGFloat, share: CGFloat, width: CGFloat, color: NSColor) {
    let angle = (180 - 180 * share) * .pi / 180
    let tip = NSPoint(x: center.x + cos(angle) * length, y: center.y + sin(angle) * length)
    let side = angle + .pi / 2
    let path = NSBezierPath()
    path.move(to: NSPoint(x: center.x + cos(side) * width, y: center.y + sin(side) * width))
    path.line(to: tip)
    path.line(to: NSPoint(x: center.x - cos(side) * width, y: center.y - sin(side) * width))
    path.close()
    color.setFill()
    path.fill()
}

// A · Dial: the panels' half-circle gauge, blue to amber to red, with a needle.
let dial = canvas {
    darkTile(top: greyTop, bottom: greyBottom)
    let center = NSPoint(x: 512, y: 430)
    let gap: CGFloat = 0.012
    arc(center: center, radius: 290, from: 0, to: 1, width: 74, color: NSColor.white.withAlphaComponent(0.08))
    arc(center: center, radius: 290, from: 0, to: 0.6 - gap, width: 74, color: blue)
    arc(center: center, radius: 290, from: 0.6 + gap, to: 0.82 - gap, width: 74, color: amber)
    arc(center: center, radius: 290, from: 0.82 + gap, to: 1, width: 74, color: red)
    needle(center: center, length: 250, share: 0.42, width: 18, color: .white)
    NSColor.white.setFill()
    NSBezierPath(ovalIn: NSRect(x: center.x - 40, y: center.y - 40, width: 80, height: 80)).fill()
    greyBottom.setFill()
    NSBezierPath(ovalIn: NSRect(x: center.x - 16, y: center.y - 16, width: 32, height: 32)).fill()
    // Three small bars under the dial: the menu bar's look in miniature.
    for (index, height) in [CGFloat(60), 100, 80].enumerated() {
        let x = 512 - 78 + CGFloat(index) * 56
        blue.withAlphaComponent(0.9).setFill()
        NSBezierPath(roundedRect: NSRect(x: x, y: 190, width: 44, height: height), xRadius: 10, yRadius: 10).fill()
    }
}

// B · Bars: the moving graph from the menu bar, rising to amber and red.
let bars = canvas {
    darkTile()
    let heights: [CGFloat] = [120, 160, 140, 220, 200, 300, 380, 470, 420]
    let width: CGFloat = 56, gap: CGFloat = 22
    let total = CGFloat(heights.count) * width + CGFloat(heights.count - 1) * gap
    let left = 512 - total / 2
    NSColor.white.withAlphaComponent(0.12).setFill()
    NSRect(x: left - 10, y: 236, width: total + 20, height: 6).fill()
    for (index, height) in heights.enumerated() {
        let color = height >= 450 ? red : height >= 400 ? amber : blue
        color.setFill()
        NSBezierPath(roundedRect: NSRect(x: left + CGFloat(index) * (width + gap), y: 250, width: width, height: height),
                     xRadius: 14, yRadius: 14).fill()
    }
}

// C · Barometer: a classic barometer face, drawn flat.
let classic = canvas {
    darkTile()
    let center = NSPoint(x: 512, y: 512)
    let bezel = NSBezierPath(ovalIn: NSRect(x: center.x - 330, y: center.y - 330, width: 660, height: 660))
    NSGradient(starting: hex(0xe6e9ee), ending: hex(0x8d95a3))!.draw(in: bezel, angle: -90)
    let face = NSBezierPath(ovalIn: NSRect(x: center.x - 296, y: center.y - 296, width: 592, height: 592))
    NSGradient(starting: hex(0xfbfaf7), ending: hex(0xe9e5dc))!.draw(in: face, angle: -90)
    // Ticks over a 270° sweep, longer every fifth; the last stretch in amber and red.
    for step in 0...45 {
        let share = CGFloat(step) / 45
        let angle = (225 - 270 * share) * .pi / 180
        let long = step % 5 == 0
        let outer: CGFloat = 262, inner: CGFloat = long ? 212 : 236
        let tick = NSBezierPath()
        tick.move(to: NSPoint(x: center.x + cos(angle) * inner, y: center.y + sin(angle) * inner))
        tick.line(to: NSPoint(x: center.x + cos(angle) * outer, y: center.y + sin(angle) * outer))
        tick.lineWidth = long ? 12 : 6
        tick.lineCapStyle = .round
        (share > 0.85 ? red : share > 0.68 ? amber : hex(0x2a3547)).setStroke()
        tick.stroke()
    }
    // The blue needle, and a short red "set" needle.
    func classicNeedle(_ share: CGFloat, length: CGFloat, width: CGFloat, color: NSColor) {
        let angle = (225 - 270 * share) * .pi / 180
        let tip = NSPoint(x: center.x + cos(angle) * length, y: center.y + sin(angle) * length)
        let side = angle + .pi / 2
        let path = NSBezierPath()
        path.move(to: NSPoint(x: center.x + cos(side) * width, y: center.y + sin(side) * width))
        path.line(to: tip)
        path.line(to: NSPoint(x: center.x - cos(side) * width, y: center.y - sin(side) * width))
        path.close()
        color.setFill()
        path.fill()
    }
    classicNeedle(0.78, length: 190, width: 12, color: red.withAlphaComponent(0.85))
    classicNeedle(0.38, length: 240, width: 16, color: hex(0x1f6fd1))
    hex(0x2a3547).setFill()
    NSBezierPath(ovalIn: NSRect(x: center.x - 34, y: center.y - 34, width: 68, height: 68)).fill()
}

let folder = CommandLine.arguments[1]
let options: [(String, String, NSBitmapImageRep)] = [("A", "Dial", dial), ("B", "Bars", bars), ("C", "Barometer", classic)]
for (letter, _, rep) in options {
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(folder)/icon-\(letter).png"))
}

// One sheet to compare them: large, then at Finder/Spotlight sizes.
let sheet = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1500, pixelsHigh: 760, bitsPerSample: 8, samplesPerPixel: 4,
                             hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: sheet)
hex(0xececef).setFill()
NSRect(x: 0, y: 0, width: 1500, height: 760).fill()
for (index, option) in options.enumerated() {
    let image = NSImage(size: NSSize(width: 1024, height: 1024))
    image.addRepresentation(option.2)
    let x = CGFloat(60 + index * 480)
    image.draw(in: NSRect(x: x, y: 300, width: 400, height: 400))
    var smallX = x + 40
    for size in [128, 64, 32, 16] as [CGFloat] {
        image.draw(in: NSRect(x: smallX, y: 150, width: size, height: size))
        smallX += size + 24
    }
    let label = NSAttributedString(string: "\(option.0) · \(option.1)", attributes: [
        .font: NSFont.systemFont(ofSize: 34, weight: .semibold), .foregroundColor: hex(0x1d1d1f)])
    label.draw(at: NSPoint(x: x + 200 - label.size().width / 2, y: 70))
}
NSGraphicsContext.restoreGraphicsState()
try! sheet.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(folder)/icon-options.png"))
print("drawn")
