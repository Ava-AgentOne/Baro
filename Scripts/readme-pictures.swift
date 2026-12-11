// Draws the pictures on Baro's GitHub page (README.md) from the app's own drawings.
// From the Baro folder, after ./build.sh:
//
//   build/Baro.app/Contents/MacOS/Baro --render <folder>
//   swift Scripts/readme-pictures.swift <folder> docs
//
// --render draws the menu, the panels, the icons and the Settings window with sample apps and
// sample history, never this Mac's own apps. This script places them on a made-up desktop:
//   screenshot-light.png, screenshot-dark.png   the menu open under Baro's icon (the graph with the
//                                               network speeds), the CPU panel beside it and the
//                                               pointer resting on its graph
//   panels-light.png, panels-dark.png           the memory, SSD and GPU panels, and under them the
//                                               network, fans (the devices under it) and battery panels
//   overlay.png                                 the game overlay's list over a made-up game
//   overlay-layouts.png                         its other two layouts: the strip and the graphs
// and copies the app icon, the menu bar icons and the Settings window.

import AppKit

let arguments = CommandLine.arguments
guard arguments.count == 3 else {
    FileHandle.standardError.write(Data("usage: swift Scripts/readme-pictures.swift <render folder> <out folder>\n".utf8))
    exit(1)
}
let source = arguments[1]
let out = arguments[2]
try FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("readme-pictures: \(message)\n".utf8))
    exit(1)
}

/// Pictures are drawn at twice their size in points, like a Retina screen.
let scale: CGFloat = 2

struct Picture {
    let image: NSImage
    let size: NSSize   // points
}

/// A picture from --render, which draws the panels at 2 pixels a point and the clear icons at 4.
func load(_ name: String, pixelsPerPoint: CGFloat = 2) -> Picture {
    guard let image = NSImage(contentsOfFile: "\(source)/\(name)"), let rep = image.representations.first else {
        fail("\(name) is missing in \(source)")
    }
    return Picture(image: image, size: NSSize(width: CGFloat(rep.pixelsWide) / pixelsPerPoint,
                                              height: CGFloat(rep.pixelsHigh) / pixelsPerPoint))
}

func colour(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
}

/// Draws a new picture (y runs downward) and saves it as PNG.
func save(_ name: String, width: CGFloat, height: CGFloat, _ draw: () -> Void) {
    guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale),
                                     bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                     colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { fail("can't draw \(name)") }
    rep.size = NSSize(width: width, height: height)   // before the context, which then draws in points
    guard let base = NSGraphicsContext(bitmapImageRep: rep) else { fail("can't draw \(name)") }
    let cg = base.cgContext
    cg.translateBy(x: 0, y: height)
    cg.scaleBy(x: 1, y: -1)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    let path = "\(out)/\(name)"
    guard let data = rep.representation(using: .png, properties: [:]),
          (try? data.write(to: URL(fileURLWithPath: path))) != nil else { fail("can't write \(path)") }
    print("Wrote \(path)")
}

func drawImage(_ image: NSImage, in rect: NSRect) {
    image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true,
               hints: [.interpolation: NSNumber(value: NSImageInterpolation.high.rawValue)])
}

struct Look {
    let name: String
    let wallpaper: [UInt32]
    let glows: [UInt32]
    let menuColour: UInt32   // what --render paints behind the menu and panels
    let bar: NSColor         // the menu bar
    let ink: NSColor         // its text and symbols
    let selected: NSColor    // behind Baro's icon while its menu is open
    let shadow: NSColor
    let border: NSColor
}

let looks = [
    Look(name: "light", wallpaper: [0xc6dbff, 0xe6d8fb, 0xffdcc8], glows: [0x8db4ff, 0xf3a9cf], menuColour: 0xf4f4f6,
         bar: colour(0xffffff, 0.5), ink: colour(0x1d1d1f), selected: colour(0x000000, 0.1),
         shadow: colour(0x000000, 0.25), border: colour(0x000000, 0.1)),
    Look(name: "dark", wallpaper: [0x0c1733, 0x21184a, 0x3b1637], glows: [0x2b5fd8, 0x8f3b90], menuColour: 0x232326,
         bar: colour(0x000000, 0.3), ink: colour(0xf5f5f7), selected: colour(0xffffff, 0.2),
         shadow: colour(0x000000, 0.6), border: colour(0xffffff, 0.14)),
]

/// A made-up desktop: a gradient with two soft glows.
func wallpaper(_ rect: NSRect, _ look: Look) {
    NSGradient(colors: look.wallpaper.map { colour($0) })?.draw(in: rect, angle: -35)
    let glows = [(look.glows[0], NSPoint(x: rect.width * 0.85, y: rect.height * 0.12), rect.width * 0.65),
                 (look.glows[1], NSPoint(x: rect.width * 0.08, y: rect.height * 0.92), rect.width * 0.6)]
    for (hex, centre, radius) in glows {
        NSGradient(colors: [colour(hex, 0.55), colour(hex, 0)])?
            .draw(fromCenter: centre, radius: 0, toCenter: centre, radius: radius, options: [])
    }
}

/// A menu or panel the way macOS shows it: rounded, with a thin edge and a shadow.
func card(_ picture: Picture, at origin: NSPoint, _ look: Look, radius: CGFloat = 12) {
    let rect = NSRect(origin: origin, size: picture.size)
    let outline = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = look.shadow
    shadow.shadowBlurRadius = 48
    shadow.shadowOffset = NSSize(width: 0, height: -18)
    shadow.set()
    colour(look.menuColour).setFill()
    outline.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.saveGraphicsState()
    outline.addClip()
    drawImage(picture.image, in: rect)
    NSGraphicsContext.restoreGraphicsState()
    look.border.setStroke()
    let edge = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: radius - 0.5, yRadius: radius - 0.5)
    edge.lineWidth = 1
    edge.stroke()
}

let barHeight: CGFloat = 28

/// The menu bar across the top; returns where Baro's icon starts.
func menuBar(width: CGFloat, _ look: Look, icon: Picture) -> CGFloat {
    look.bar.setFill()
    NSRect(x: 0, y: 0, width: width, height: barHeight).fill()

    func text(_ string: String, weight: NSFont.Weight) -> NSAttributedString {
        NSAttributedString(string: string, attributes: [.font: NSFont.systemFont(ofSize: 13, weight: weight),
                                                        .foregroundColor: look.ink])
    }
    // The app in front and its menus, on the left.
    var x: CGFloat = 18
    for (index, title) in ["Finder", "File", "Edit", "View", "Go"].enumerated() {
        let label = text(title, weight: index == 0 ? .bold : .regular)
        label.draw(at: NSPoint(x: x, y: (barHeight - label.size().height) / 2))
        x += label.size().width + 20
    }
    // From the right: the clock, macOS's own items, then Baro, highlighted because its menu is open.
    let clock = text("Sun 6 Dec  9:41", weight: .medium)
    x = width - 16 - clock.size().width
    clock.draw(at: NSPoint(x: x, y: (barHeight - clock.size().height) / 2))
    let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
        .applying(NSImage.SymbolConfiguration(paletteColors: [look.ink]))
    for symbol in ["switch.2", "magnifyingglass", "wifi", "battery.75percent"] {
        guard let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) else { continue }
        x -= 18 + image.size.width
        drawImage(image, in: NSRect(x: x, y: ((barHeight - image.size.height) / 2).rounded(),
                                    width: image.size.width, height: image.size.height))
    }
    x -= 16 + icon.size.width
    look.selected.setFill()
    NSBezierPath(roundedRect: NSRect(x: x - 5, y: 3, width: icon.size.width + 10, height: barHeight - 6),
                 xRadius: 7, yRadius: 7).fill()
    drawImage(icon.image, in: NSRect(x: x, y: (barHeight - icon.size.height) / 2,
                                     width: icon.size.width, height: icon.size.height))
    return x
}

/// The arrow pointer, resting on the CPU row: drawn, since the system's cursor picture doesn't
/// draw into a picture.
func pointer(at tip: NSPoint) {
    let corners: [(CGFloat, CGFloat)] = [(0, 0), (0, 17), (4.1, 13.2), (7, 19.8), (9.7, 18.6), (6.9, 12.3), (12.2, 12.3)]
    let arrow = NSBezierPath()
    arrow.move(to: tip)
    for (x, y) in corners.dropFirst() { arrow.line(to: NSPoint(x: tip.x + x, y: tip.y + y)) }
    arrow.close()
    arrow.lineJoinStyle = .round
    arrow.lineWidth = 2.6
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = colour(0x000000, 0.4)
    shadow.shadowBlurRadius = 6
    shadow.shadowOffset = NSSize(width: 0, height: -3)
    shadow.set()
    NSColor.white.setStroke()
    arrow.stroke()
    NSGraphicsContext.restoreGraphicsState()
    NSColor.black.setFill()
    arrow.fill()
}

// The menu open under Baro's icon, with the pointer on the CPU row and its panel beside it.
for look in looks {
    let menu = load("menu-cpu-\(look.name).png")
    let panel = load("cpu-panel-hover-\(look.name).png")   // the pointer rests on its graph
    let icon = load("icon-graph-network-\(look.name)-clear.png", pixelsPerPoint: 4)
    let width: CGFloat = 680   // room for the panel left of the menu, now that the icon is wider
    let menuY = barHeight + 5
    let panelY = menuY + 45   // level with the CPU row, as macOS places a side panel
    let height = panelY + panel.size.height + 40
    save("screenshot-\(look.name).png", width: width, height: height) {
        wallpaper(NSRect(x: 0, y: 0, width: width, height: height), look)
        let menuX = menuBar(width: width, look, icon: icon) - 9
        card(menu, at: NSPoint(x: menuX, y: menuY), look)
        let panelX = menuX - panel.size.width + 4
        card(panel, at: NSPoint(x: panelX, y: panelY), look)
        // On the CPU panel's graph, where --render's hover sits (70% across, in its second card).
        pointer(at: NSPoint(x: panelX + 20 + 0.7 * 200, y: panelY + 232 + 30))
    }
}

// The memory, SSD and GPU panels in a row, the network, fans and battery panels under them, and
// the short devices panel under the fans panel (2026-12-11): each row is columns of stacked panels.
for look in looks {
    let rows = [[["ram-panel"], ["ssd-panel"], ["gpu-panel"]],
                [["network-panel"], ["fans-panel", "devices-panel"], ["battery-panel"]]]
        .map { $0.map { $0.map { load("\($0)-\(look.name).png") } } }
    let margin: CGFloat = 36, gap: CGFloat = 28
    let columnWidth = { (column: [Picture]) in column.map(\.size.width).max() ?? 0 }
    let columnHeight = { (column: [Picture]) in column.reduce(0) { $0 + $1.size.height } + gap * CGFloat(column.count - 1) }
    let rowWidth = { (row: [[Picture]]) in row.reduce(0) { $0 + columnWidth($1) } + gap * CGFloat(row.count - 1) }
    let rowHeight = { (row: [[Picture]]) in row.map(columnHeight).max() ?? 0 }
    let width = margin * 2 + (rows.map(rowWidth).max() ?? 0)
    let height = margin * 2 + rows.reduce(0) { $0 + rowHeight($1) } + gap * CGFloat(rows.count - 1)
    save("panels-\(look.name).png", width: width, height: height) {
        wallpaper(NSRect(x: 0, y: 0, width: width, height: height), look)
        var y = margin
        for row in rows {
            var x = (width - rowWidth(row)) / 2
            for column in row {
                var top = y
                for panel in column {
                    card(panel, at: NSPoint(x: x, y: top), look)
                    top += panel.size.height + gap
                }
                x += columnWidth(column) + gap
            }
            y += rowHeight(row) + gap
        }
    }
}

// The app icon at 256 pixels, from the 1024-pixel original.
guard let appIcon = NSImage(contentsOfFile: "Design/app-icon/icon-A-dial.png") else { fail("run this from the Baro folder") }
scaleIcon: do {
    let size: CGFloat = 256
    guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                                     bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                     colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { break scaleIcon }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    appIcon.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(out)/icon.png"))
    print("Wrote \(out)/icon.png")
}

// As they are: the menu bar icons (drawn 6 times larger) and the Settings window.
// The game overlay (1.0): the list over a made-up game (only shapes: no real game is shown), and the
// strip and the graphs on their own.
enum GameScene {
    static func draw(in rect: NSRect, crosshair: Bool = true) {
        NSGradient(colors: [colour(0x0b1030), colour(0x3a1d5c), colour(0xc2507a), colour(0xf3a25b)],
                   atLocations: [0, 0.45, 0.78, 1], colorSpace: .sRGB)?.draw(in: rect, angle: 90)
        let sun = NSPoint(x: rect.minX + rect.width * 0.62, y: rect.minY + rect.height * 0.62)
        NSGradient(colors: [colour(0xffe2a8, 0.95), colour(0xffb36b, 0)])?
            .draw(fromCenter: sun, radius: 0, toCenter: sun, radius: rect.height * 0.32, options: [])
        for (hex, base, swing, seed) in [(0x5b2a6e, 0.66, 0.13, 1.3), (0x34194d, 0.74, 0.11, 2.1), (0x170c2b, 0.84, 0.09, 3.4)]
            as [(UInt32, CGFloat, CGFloat, Double)] {
            let ridge = NSBezierPath()
            ridge.move(to: NSPoint(x: rect.minX, y: rect.maxY))
            for step in 0...48 {
                let f = CGFloat(step) / 48
                let wave = sin(Double(f) * 7 + seed) * 0.55 + sin(Double(f) * 17 + seed * 2) * 0.3 + sin(Double(f) * 3 + seed) * 0.4
                ridge.line(to: NSPoint(x: rect.minX + f * rect.width, y: rect.minY + rect.height * (base - swing * CGFloat(wave) * 0.5)))
            }
            ridge.line(to: NSPoint(x: rect.maxX, y: rect.maxY))
            ridge.close()
            colour(hex).setFill()
            ridge.fill()
        }
        // The game's own markings: health, a round map, a crosshair.
        let health = NSRect(x: rect.minX + 28, y: rect.maxY - 42, width: 190, height: 12)
        colour(0xffffff, 0.25).setFill()
        NSBezierPath(roundedRect: health, xRadius: 6, yRadius: 6).fill()
        colour(0xe5484d).setFill()
        NSBezierPath(roundedRect: NSRect(x: health.minX, y: health.minY, width: health.width * 0.72, height: health.height),
                     xRadius: 6, yRadius: 6).fill()
        let map = NSRect(x: rect.maxX - 118, y: rect.maxY - 118, width: 90, height: 90)
        colour(0x000000, 0.35).setFill()
        NSBezierPath(ovalIn: map).fill()
        colour(0xffffff, 0.5).setStroke()
        let ring = NSBezierPath(ovalIn: map.insetBy(dx: 1, dy: 1))
        ring.lineWidth = 1.5
        ring.stroke()
        colour(0xffd166).setFill()
        NSBezierPath(ovalIn: NSRect(x: map.midX - 4, y: map.midY - 4, width: 8, height: 8)).fill()
        guard crosshair else { return }
        let centre = NSPoint(x: rect.midX, y: rect.midY + 12)
        colour(0xffffff, 0.8).setStroke()
        for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] as [(CGFloat, CGFloat)] {
            let line = NSBezierPath()
            line.move(to: NSPoint(x: centre.x + dx * 6, y: centre.y + dy * 6))
            line.line(to: NSPoint(x: centre.x + dx * 14, y: centre.y + dy * 14))
            line.lineWidth = 2
            line.stroke()
        }
    }
}

overlay: do {
    let list = load("overlay-list-clear.png")
    let width: CGFloat = 1200, height: CGFloat = 675
    save("overlay.png", width: width, height: height) {
        GameScene.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
        drawImage(list.image, in: NSRect(x: 18, y: 18, width: list.size.width, height: list.size.height))
    }
    let strip = load("overlay-strip-clear.png"), graphs = load("overlay-graphs-clear.png")
    let margin: CGFloat = 28, gap: CGFloat = 24
    let sheetWidth = margin * 2 + max(strip.size.width, graphs.size.width)
    let sheetHeight = margin * 2 + strip.size.height + gap + graphs.size.height
    save("overlay-layouts.png", width: sheetWidth, height: sheetHeight) {
        GameScene.draw(in: NSRect(x: 0, y: 0, width: sheetWidth, height: sheetHeight), crosshair: false)
        drawImage(strip.image, in: NSRect(x: (sheetWidth - strip.size.width) / 2, y: margin, width: strip.size.width, height: strip.size.height))
        drawImage(graphs.image, in: NSRect(x: (sheetWidth - graphs.size.width) / 2, y: margin + strip.size.height + gap,
                                           width: graphs.size.width, height: graphs.size.height))
    }
}

for name in ["icon-graph", "icon-cores", "icon-graph-network", "settings", "settings-overlay"] {
    for look in looks {
        let file = "\(name)-\(look.name).png"
        try? FileManager.default.removeItem(atPath: "\(out)/\(file)")
        try FileManager.default.copyItem(atPath: "\(source)/\(file)", toPath: "\(out)/\(file)")
        print("Copied \(out)/\(file)")
    }
}
