// Pictures for what was asked on 2026-12-11 (rule 1: pictures first): a game overlay, a small
// see-through panel of live readings over a full-screen game, shown and hidden by a shortcut, with
// everything about it chosen in Settings, for version 1.0. Nothing here is in the app yet. It is
// compiled together with Baro's own sources, so the colours, the menu lines and the Settings controls
// are the real ones. From the Baro folder:
//
//   swiftc -swift-version 5 -framework IOKit -o <scratch>/draw-overlay \
//       $(find Sources/Baro -name '*.swift' ! -name main.swift) Design/overlay/draw_overlay_screens.swift
//   <scratch>/draw-overlay Design/overlay
//
// Writes overlay-layouts.png (three layouts over a made-up game scene: no real game is shown) and
// overlay-settings-light.png / -dark.png (the Settings section and the menu line). Every reading is made up.

import AppKit
import SwiftUI

@main
enum DrawOverlayScreens {
    static func main() {
        _ = NSApplication.shared
        let folder = CommandLine.arguments.dropFirst().first ?? "."
        save(LayoutsSheet.image(), to: "\(folder)/overlay-layouts.png")
        for (mode, name) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            guard let appearance = NSAppearance(named: name) else { continue }
            save(SettingsSheet.image(appearance: appearance), to: "\(folder)/overlay-settings-\(mode).png")
        }
        print("Drawn into \(folder)")
    }

    static func save(_ image: NSImage, to path: String) {
        let size = image.size
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}

// MARK: The made-up game scene

enum Scene {
    /// A dusk landscape with the game's own markings (health, map, crosshair): only shapes.
    static func draw(in rect: NSRect) {
        NSGradient(colors: [NSColor(hex: 0x0b1030), NSColor(hex: 0x3a1d5c), NSColor(hex: 0xc2507a), NSColor(hex: 0xf3a25b)],
                   atLocations: [0, 0.45, 0.78, 1], colorSpace: .sRGB)?.draw(in: rect, angle: 90)
        let sun = NSPoint(x: rect.minX + rect.width * 0.62, y: rect.minY + rect.height * 0.62)
        NSGradient(colors: [NSColor(hex: 0xffe2a8, alpha: 0.95), NSColor(hex: 0xffb36b, alpha: 0)])?
            .draw(fromCenter: sun, radius: 0, toCenter: sun, radius: rect.height * 0.32, options: [])
        let layers: [(UInt32, CGFloat, CGFloat, Double)] = [(0x5b2a6e, 0.66, 0.13, 1.3), (0x34194d, 0.74, 0.11, 2.1), (0x170c2b, 0.84, 0.09, 3.4)]
        for (colour, base, swing, seed) in layers {
            let ridge = NSBezierPath()
            ridge.move(to: NSPoint(x: rect.minX, y: rect.maxY))
            for step in 0...40 {
                let f = CGFloat(step) / 40
                let wave = sin(Double(f) * 7 + seed) * 0.55 + sin(Double(f) * 17 + seed * 2) * 0.3 + sin(Double(f) * 3 + seed) * 0.4
                ridge.line(to: NSPoint(x: rect.minX + f * rect.width, y: rect.minY + rect.height * (base - swing * CGFloat(wave) * 0.5)))
            }
            ridge.line(to: NSPoint(x: rect.maxX, y: rect.maxY))
            ridge.close()
            NSColor(hex: colour).setFill()
            ridge.fill()
        }
        // The game's own markings: health, a round map, a crosshair.
        let health = NSRect(x: rect.minX + 22, y: rect.maxY - 34, width: 150, height: 10)
        NSColor.white.withAlphaComponent(0.25).setFill()
        NSBezierPath(roundedRect: health, xRadius: 5, yRadius: 5).fill()
        NSColor(hex: 0xe5484d).setFill()
        NSBezierPath(roundedRect: NSRect(x: health.minX, y: health.minY, width: health.width * 0.72, height: health.height), xRadius: 5, yRadius: 5).fill()
        let map = NSRect(x: rect.maxX - 92, y: rect.maxY - 92, width: 70, height: 70)
        NSColor.black.withAlphaComponent(0.35).setFill()
        NSBezierPath(ovalIn: map).fill()
        NSColor.white.withAlphaComponent(0.5).setStroke()
        let ring = NSBezierPath(ovalIn: map.insetBy(dx: 1, dy: 1)); ring.lineWidth = 1.5; ring.stroke()
        NSColor(hex: 0xffd166).setFill()
        NSBezierPath(ovalIn: NSRect(x: map.midX - 3, y: map.midY - 3, width: 6, height: 6)).fill()
        let centre = NSPoint(x: rect.midX, y: rect.midY + 10)
        NSColor.white.withAlphaComponent(0.8).setStroke()
        for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] as [(CGFloat, CGFloat)] {
            let line = NSBezierPath()
            line.move(to: NSPoint(x: centre.x + dx * 5, y: centre.y + dy * 5))
            line.line(to: NSPoint(x: centre.x + dx * 12, y: centre.y + dy * 12))
            line.lineWidth = 2
            line.stroke()
        }
    }
}

// MARK: The overlay

/// One reading as the overlay shows it.
struct Reading {
    let label: String
    let colour: NSColor
    let parts: [(text: String, alert: Double)]   // alert 0…1 picks white, amber (0.7) or red (0.9)
    let graph: [Double]
    var short: [(text: String, alert: Double)]? = nil   // the strip's and the tiles' shorter form

    var brief: [(text: String, alert: Double)] { short ?? parts }
}

enum Overlay {
    static let readings: [Reading] = [
        Reading(label: "CPU", colour: Palette.speedDown, parts: [("34%", 0.34), ("62°", 0.3), ("4.2 GHz", 0)], graph: wave(0.30, 0.10, 1),
                short: [("34%", 0.34), ("62°", 0.3)]),
        Reading(label: "GPU", colour: NSColor(hex: 0x3ddc97), parts: [("88%", 0.88), ("71°", 0.45)], graph: wave(0.84, 0.07, 2)),
        Reading(label: "RAM", colour: NSColor(hex: 0xb48cff), parts: [("18.2 GB", 0)], graph: wave(0.38, 0.02, 3)),
        Reading(label: "FANS", colour: Palette.speedUp, parts: [("2,950 rpm", 0)], graph: wave(0.53, 0.05, 4), short: [("2,950", 0)]),
        Reading(label: "NET", colour: Palette.speedDown, parts: [("↓ 9.6", 0), ("↑ 0.7 Mbit/s", 0)], graph: wave(0.2, 0.15, 5),
                short: [("↓9.6", 0), ("↑0.7", 0)]),
        Reading(label: "PAD", colour: NSColor(hex: 0x30d158), parts: [("64%", 0)], graph: (0..<60).map { 0.70 - Double($0) * 0.001 }),
        Reading(label: "TIME", colour: NSColor.white.withAlphaComponent(0.6), parts: [("9:41 PM", 0)], graph: [], short: [("9:41", 0)]),
    ]

    static func wave(_ base: Double, _ swing: Double, _ seed: Double) -> [Double] {
        (0..<60).map { i in
            let x = Double(i)
            return min(1, max(0, base + swing * (sin(x * 0.45 + seed) + 0.5 * sin(x * 1.3 + seed * 2))))
        }
    }

    static func valueColour(_ alert: Double) -> NSColor {
        alert >= 0.9 ? NSColor(hex: 0xff5a5f) : alert >= 0.7 ? Palette.amber : .white
    }

    static let labelFont = NSFont.systemFont(ofSize: 10.5, weight: .heavy)
    static let valueFont = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold)

    @discardableResult
    static func text(_ string: String, at point: NSPoint, font: NSFont, colour: NSColor, alignRight: Bool = false) -> CGFloat {
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.6)
        shadow.shadowBlurRadius = 2
        shadow.shadowOffset = NSSize(width: 0, height: -1)
        let attributed = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: colour, .shadow: shadow,
                                                                         .kern: font == labelFont ? 0.6 : 0])
        let width = attributed.size().width
        attributed.draw(at: NSPoint(x: alignRight ? point.x - width : point.x, y: point.y))
        return width
    }

    static func background(_ rect: NSRect, alpha: CGFloat = 0.45) {
        NSColor.black.withAlphaComponent(alpha).setFill()
        NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8).fill()
    }

    /// A: one line across the top (like Steam's level 2 and MangoHud's horizontal layout).
    static func strip(centredAt x: CGFloat, top y: CGFloat) {
        let items = readings
        func width(_ reading: Reading) -> CGFloat {
            let label = NSAttributedString(string: reading.label, attributes: [.font: labelFont, .kern: 0.6]).size().width
            return label + 6 + reading.brief.map { NSAttributedString(string: $0.text, attributes: [.font: valueFont]).size().width }
                .reduce(0) { $0 + $1 + 5 } - 5
        }
        let gap: CGFloat = 13
        let total = items.map(width).reduce(0, +) + gap * CGFloat(items.count - 1) + 24
        let rect = NSRect(x: x - total / 2, y: y, width: total, height: 26)
        background(rect)
        var cursor = rect.minX + 12
        for (index, reading) in items.enumerated() {
            cursor += text(reading.label, at: NSPoint(x: cursor, y: y + 6.5), font: labelFont, colour: reading.colour) + 6
            for part in reading.brief {
                cursor += text(part.text, at: NSPoint(x: cursor, y: y + 4.5), font: valueFont, colour: valueColour(part.alert)) + 5
            }
            cursor += gap - 5
            if index < items.count - 1 {
                NSColor.white.withAlphaComponent(0.22).setFill()
                NSRect(x: cursor - gap / 2, y: y + 7, width: 1, height: 12).fill()
            }
        }
    }

    /// B: a list in a corner (like RivaTuner's OSD and Steam's level 3).
    static func list(left x: CGFloat, top y: CGFloat) {
        let rowHeight: CGFloat = 20, width: CGFloat = 218
        let rect = NSRect(x: x, y: y, width: width, height: 12 + rowHeight * CGFloat(readings.count))
        background(rect)
        for (index, reading) in readings.enumerated() {
            let rowY = y + 6 + CGFloat(index) * rowHeight
            text(reading.label, at: NSPoint(x: x + 10, y: rowY + 3), font: labelFont, colour: reading.colour)
            var cursor = x + 54
            for part in reading.parts {
                cursor += text(part.text, at: NSPoint(x: cursor, y: rowY + 1), font: valueFont, colour: valueColour(part.alert)) + 9
            }
        }
    }

    /// C: small graphs (like the Xbox Game Bar's Performance widget and RivaTuner's graphs).
    static func graphs(right x: CGFloat, top y: CGFloat) {
        let items = readings.filter { !$0.graph.isEmpty }.prefix(6)
        let tile = NSSize(width: 118, height: 56), gap: CGFloat = 6, columns = 2
        let rows = (items.count + columns - 1) / columns
        let rect = NSRect(x: x - (tile.width * 2 + gap + 16), y: y,
                          width: tile.width * 2 + gap + 16, height: CGFloat(rows) * tile.height + CGFloat(rows - 1) * gap + 16)
        background(rect)
        for (index, reading) in items.enumerated() {
            let column = index % columns, row = index / columns
            let origin = NSPoint(x: rect.minX + 8 + CGFloat(column) * (tile.width + gap), y: rect.minY + 8 + CGFloat(row) * (tile.height + gap))
            NSColor.white.withAlphaComponent(0.06).setFill()
            NSBezierPath(roundedRect: NSRect(origin: origin, size: tile), xRadius: 5, yRadius: 5).fill()
            text(reading.label, at: NSPoint(x: origin.x + 7, y: origin.y + 5), font: labelFont, colour: reading.colour)
            let first = reading.brief[0]
            text(first.text, at: NSPoint(x: origin.x + tile.width - 7, y: origin.y + 3), font: valueFont,
                 colour: valueColour(first.alert), alignRight: true)
            let chart = NSRect(x: origin.x + 7, y: origin.y + 24, width: tile.width - 14, height: 26)
            let line = NSBezierPath()
            for (i, value) in reading.graph.enumerated() {
                let point = NSPoint(x: chart.minX + CGFloat(i) / CGFloat(reading.graph.count - 1) * chart.width,
                                    y: chart.maxY - CGFloat(value) * chart.height)
                i == 0 ? line.move(to: point) : line.line(to: point)
            }
            let area = line.copy() as! NSBezierPath
            area.line(to: NSPoint(x: chart.maxX, y: chart.maxY))
            area.line(to: NSPoint(x: chart.minX, y: chart.maxY))
            area.close()
            reading.colour.withAlphaComponent(0.22).setFill()
            area.fill()
            line.lineWidth = 1.5
            reading.colour.setStroke()
            line.stroke()
        }
    }
}

// MARK: The layouts sheet

enum LayoutsSheet {
    /// Each made-up screen at 900 points across, about half a real screen, so the overlay's size reads true.
    static let scene = NSSize(width: 900, height: 506)

    static func image() -> NSImage {
        let margin: CGFloat = 40, gap: CGFloat = 40, headingHeight: CGFloat = 62, introHeight: CGFloat = 96
        let titles = [("A · Strip", "One line across the top: the most room for the game. Like Steam's second level and MangoHud's horizontal layout."),
                      ("B · List", "A box in a corner, one reading a line: the classic look of MSI Afterburner with RivaTuner, and Steam's third level."),
                      ("C · Graphs", "Small graphs of the last minute beside each number, like the Xbox Game Bar's Performance widget.")]
        let block = headingHeight + scene.height
        let size = NSSize(width: margin * 2 + scene.width, height: margin * 2 + introHeight + block * 3 + gap * 2)
        return NSImage(size: size, flipped: true) { rect in
            NSColor(hex: 0x141416).setFill()
            rect.fill()
            NSAttributedString(string: "The game overlay: three layouts", attributes: [
                .font: NSFont.systemFont(ofSize: 20, weight: .bold), .foregroundColor: NSColor.white,
            ]).draw(at: NSPoint(x: margin, y: margin))
            NSAttributedString(string: "Shown and hidden with a shortcut (⌃⌥⌘O at first), or from Baro's menu. Clicks go straight through it to the game. Every part is chosen in Settings: the layout, which readings and in what order, where it sits, its size, how see-through it is, its colours and how often it updates. The readings and the game are made up.", attributes: [
                .font: NSFont.systemFont(ofSize: 13), .foregroundColor: NSColor.white.withAlphaComponent(0.7),
            ]).draw(with: NSRect(x: margin, y: margin + 30, width: scene.width, height: introHeight - 34), options: [.usesLineFragmentOrigin])
            for (index, (title, note)) in titles.enumerated() {
                let top = margin + introHeight + CGFloat(index) * (block + gap)
                NSAttributedString(string: title, attributes: [.font: NSFont.systemFont(ofSize: 16, weight: .bold),
                                                               .foregroundColor: NSColor.white]).draw(at: NSPoint(x: margin, y: top))
                NSAttributedString(string: note, attributes: [.font: NSFont.systemFont(ofSize: 12.5),
                                                              .foregroundColor: NSColor.white.withAlphaComponent(0.65)])
                    .draw(with: NSRect(x: margin, y: top + 24, width: scene.width, height: headingHeight - 28), options: [.usesLineFragmentOrigin])
                let frame = NSRect(x: margin, y: top + headingHeight, width: scene.width, height: scene.height)
                NSGraphicsContext.saveGraphicsState()
                NSBezierPath(roundedRect: frame, xRadius: 10, yRadius: 10).addClip()
                Scene.draw(in: frame)
                switch index {
                case 0: Overlay.strip(centredAt: frame.midX, top: frame.minY + 12)
                case 1: Overlay.list(left: frame.minX + 16, top: frame.minY + 16)
                default: Overlay.graphs(right: frame.maxX - 16, top: frame.minY + 16)
                }
                NSGraphicsContext.restoreGraphicsState()
            }
            return true
        }
    }
}

// MARK: The settings

struct OverlaySettingsMock: View {
    private let readings: [(String, Bool)] = [
        ("CPU use", true), ("CPU temperature", true), ("CPU speed", true), ("GPU use", true), ("GPU temperature", true),
        ("Memory used", true), ("Fans", true), ("Network", true), ("Controller battery", true), ("Mac battery", false),
        ("Clock", true),
    ]

    var body: some View {
        Form {
            Section("Game overlay") {
                Toggle(isOn: .constant(true)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Show the overlay")
                        Text("Floats over your game; clicks go straight through to it").font(.caption).foregroundStyle(.secondary)
                    }
                }
                LabeledContent("Shortcut") {
                    Text("⌃⌥⌘O").font(.system(.body, design: .rounded).weight(.medium))
                        .padding(.horizontal, 10).padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary))
                }
                Picker("Layout", selection: .constant(1)) {
                    Text("Strip").tag(0)
                    Text("List").tag(1)
                    Text("Graphs").tag(2)
                }
                .pickerStyle(.segmented)
                Picker(selection: .constant(0)) {
                    Text("Top left").tag(0)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Position")
                        Text("Or drag it while this window is open").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Picker("Size", selection: .constant(1)) {
                    Text("Small").tag(0)
                    Text("Medium").tag(1)
                    Text("Large").tag(2)
                }
                .pickerStyle(.segmented)
                LabeledContent("Background") {
                    Slider(value: .constant(0.45)).frame(width: 190)
                }
                Picker("Colours", selection: .constant(0)) {
                    Text("Baro's: amber when busy, red near the limit").tag(0)
                }
                Picker("Refresh", selection: .constant(1)) {
                    Text("Every second").tag(1)
                }
                Toggle("Show in screenshots and recordings", isOn: .constant(false))
            }
            Section("Readings, in this order (drag to change it)") {
                ForEach(readings, id: \.0) { reading in
                    HStack {
                        Image(systemName: "line.3.horizontal").foregroundStyle(.tertiary)
                        Toggle(reading.0, isOn: .constant(reading.1)).toggleStyle(.checkbox)
                    }
                }
            }
            Section("Frames per second") {
                Toggle(isOn: .constant(false)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Apple's FPS counter in games")
                        Text("macOS's own counter, in the game's corner, for games opened after you switch it on")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
    }
}

enum SettingsSheet {
    static func image(appearance: NSAppearance) -> NSImage {
        // The Settings section, laid out in an off-screen window like the app's own Settings picture.
        let hosting = NSHostingView(rootView: OverlaySettingsMock())
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: hosting.fittingSize), styleMask: [.titled],
                              backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = hosting
        hosting.frame = NSRect(origin: .zero, size: hosting.fittingSize)
        hosting.layoutSubtreeIfNeeded()
        let settings = snapshot(hosting, appearance: appearance, background: .windowBackgroundColor)

        // The bottom of Baro's menu with the new line.
        let pieces: [NSView] = [MenuSeparatorView(),
                                MenuActionView(title: "Show game overlay", shortcut: "⌃⌥⌘O", roundBottom: false) {},
                                MenuActionView(title: "Settings…", shortcut: "⌘,", roundBottom: false) {},
                                MenuActionView(title: "Quit Baro", shortcut: "⌘Q", roundBottom: true) {}]
        let menuHeight = pieces.reduce(0) { $0 + $1.frame.height }
        let menuView = OverlaySheetView(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width, height: menuHeight))
        var top: CGFloat = 0
        for piece in pieces {
            piece.frame.origin = NSPoint(x: 0, y: top)
            menuView.addSubview(piece)
            top += piece.frame.height
        }
        let menuWindow = NSWindow(contentRect: menuView.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        menuWindow.appearance = appearance
        menuWindow.contentView = menuView
        let menu = snapshot(menuView, appearance: appearance, background: nil)

        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let margin: CGFloat = 40, gap: CGFloat = 56, headingHeight: CGFloat = 96
        let width: CGFloat = margin * 2 + settings.size.width + gap + menu.size.width
        let tallest: CGFloat = max(settings.size.height, menu.size.height)
        let size = NSSize(width: width, height: margin * 2 + headingHeight + tallest)
        return NSImage(size: size, flipped: true) { rect in
            appearance.performAsCurrentDrawingAppearance {
                NSColor(hex: dark ? 0x141416 : 0xdfe2e7).setFill()
                rect.fill()
                heading("Settings › Game overlay", note: "A new section in Baro's Settings. Changes show on the overlay at once; while this window is open the overlay can be dragged into place.",
                        x: margin, width: settings.size.width)
                frame(settings, at: NSPoint(x: margin, y: margin + headingHeight), dark: dark)
                let menuX = margin + settings.size.width + gap
                heading("In the menu", note: "A line above Settings shows or hides it, with the shortcut beside it.",
                        x: menuX, width: menu.size.width)
                frame(menu, at: NSPoint(x: menuX, y: margin + headingHeight), dark: dark)
            }
            return true
        }

        func heading(_ title: String, note: String, x: CGFloat, width: CGFloat) {
            NSAttributedString(string: title, attributes: [.font: NSFont.systemFont(ofSize: 17, weight: .bold),
                                                           .foregroundColor: NSColor.labelColor]).draw(at: NSPoint(x: x, y: margin))
            NSAttributedString(string: note, attributes: [.font: NSFont.systemFont(ofSize: 12.5), .foregroundColor: NSColor.secondaryLabelColor])
                .draw(with: NSRect(x: x, y: margin + 28, width: width, height: headingHeight - 34), options: [.usesLineFragmentOrigin])
        }

        func frame(_ image: NSImage, at origin: NSPoint, dark: Bool) {
            let rect = NSRect(origin: origin, size: image.size)
            let shape = NSBezierPath(roundedRect: rect, xRadius: 10, yRadius: 10)
            NSGraphicsContext.saveGraphicsState()
            let shadow = NSShadow()
            shadow.shadowColor = NSColor.black.withAlphaComponent(dark ? 0.55 : 0.22)
            shadow.shadowBlurRadius = 22
            shadow.shadowOffset = NSSize(width: 0, height: -6)
            shadow.set()
            NSColor(hex: dark ? 0x1c1c1e : 0xebebee).setFill()
            shape.fill()
            NSGraphicsContext.restoreGraphicsState()
            NSGraphicsContext.saveGraphicsState()
            shape.addClip()
            image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            NSGraphicsContext.restoreGraphicsState()
        }
    }

    static func snapshot(_ view: NSView, appearance: NSAppearance, background: NSColor?) -> NSImage {
        let size = view.bounds.size
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return NSImage() }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        appearance.performAsCurrentDrawingAppearance {
            if let background {
                background.setFill()
            } else {
                PanelDrawing.panelBackground(NSRect(origin: .zero, size: size))
            }
            if background != nil { NSRect(origin: .zero, size: size).fill() }
        }
        NSGraphicsContext.restoreGraphicsState()
        appearance.performAsCurrentDrawingAppearance { view.cacheDisplay(in: view.bounds, to: rep) }
        let image = NSImage(size: size)
        image.addRepresentation(rep)
        return image
    }
}

/// A plain container whose y axis runs downward, for stacking menu pieces.
final class OverlaySheetView: NSView {
    override var isFlipped: Bool { true }
}
