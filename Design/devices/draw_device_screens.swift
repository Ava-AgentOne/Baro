// Pictures for what was asked on 2026-12-10 (rule 1: pictures first): the batteries of other
// devices (mouse, keyboard, game controller) under the Mac's own battery. Nothing here is in the
// app yet. It is compiled together with Baro's own sources, so the menu, rows, cards, graph, switch
// and hover label are the real ones; only the new pieces are drawn here. From the Baro folder:
//
//   swiftc -swift-version 5 -framework IOKit -o <scratch>/draw-devices \
//       $(find Sources/Baro -name '*.swift' ! -name main.swift) Design/devices/draw_device_screens.swift
//   <scratch>/draw-devices Design/devices
//
// Writes devices-light.png and devices-dark.png. The devices and their charge are made up.

import AppKit

@main
enum DrawDeviceScreens {
    static func main() {
        _ = NSApplication.shared
        // The switch shows "1d"; kept in memory only, so nothing is written to any settings.
        UserDefaults.standard.register(defaults: [Settings.Key.graphRange: GraphRange.day.rawValue])
        GraphClock.fixed = Sample.end
        let folder = CommandLine.arguments.dropFirst().first ?? "."
        for (mode, name) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            guard let appearance = NSAppearance(named: name) else { continue }
            let (oneRowMenu, rowTop) = menu(eachDevice: false)
            let (eachRowMenu, _) = menu(eachDevice: true)
            let sheet = Sheet(appearance: appearance,
                              oneRow: snapshot(oneRowMenu, appearance), devicesRowTop: rowTop,
                              panel: snapshot(DevicesPanelMock(), appearance),
                              eachRow: snapshot(eachRowMenu, appearance))
            save(sheet.image(), to: "\(folder)/devices-\(mode).png")
        }
        print("Drawn into \(folder)")
    }

    /// Baro's real menu with the devices under Battery: one "Devices" row (the pointer on it), or
    /// a row for each device.
    static func menu(eachDevice: Bool) -> (NSView, CGFloat) {
        var battery = RowSummary(value: "70%", detail: "Charging · 1:10 to full", fraction: 0.7)
        battery.icon = .symbol("battery.100percent.bolt")
        battery.iconColor = Palette.charging
        battery.barColor = Palette.charging
        var rows: [(String, RowIcon, RowSummary, Bool)] = [
            ("CPU", .symbol("cpu"), RowSummary(value: "9%", detail: "48° · 2.21 GHz", fraction: 0.09), false),
            ("RAM", .symbol("memorychip"), RowSummary(value: "66%", detail: "31.6 of 48 GB · pressure 20%", fraction: 0.66, alert: 0.2), false),
            ("SSD", .symbol("internaldrive"), RowSummary(value: "39%", detail: "554 GB free of 995 GB · 33°", fraction: 0.39), false),
            ("GPU", .drawn(.graphicsCard), RowSummary(value: "4%", detail: "42° · 720 MB in use", fraction: 0.04), false),
            ("Network", .symbol("network"), RowSummary(value: "9.6 Mbit/s", detail: "↑ 680 Kbit/s · Wi-Fi", fraction: 0.01), false),
            ("Fans", .symbol("fan"), RowSummary(value: "Off", detail: "2 fans · resting, the Mac is cool", fraction: 0), false),
            ("Battery", .symbol("battery.100percent.bolt"), battery, false),
        ]
        if eachDevice {
            for device in Sample.devices {
                rows.append((device.name, .symbol(device.symbol), Devices.row(device), false))
            }
        } else {
            rows.append(("Devices", .symbol("computermouse"), Devices.summary(Sample.devices), true))
        }
        var pieces: [NSView] = [MenuHeaderView(title: "MacBook Pro", subtitle: "Apple M5 Pro · 18 cores · 48 GB"),
                                MenuSeparatorView()]
        var rowTop: CGFloat = 0
        for (title, icon, summary, highlighted) in rows {
            let row = MenuRowView(title: title, icon: icon, summary: summary)
            row.showsHighlight = highlighted
            if highlighted { rowTop = pieces.reduce(0) { $0 + $1.frame.height } }
            pieces.append(row)
        }
        pieces += [MenuSeparatorView(),
                   MenuActionView(title: "Settings…", shortcut: "⌘,", roundBottom: false) {},
                   MenuActionView(title: "Quit Baro", shortcut: "⌘Q", roundBottom: true) {}]
        return (stack(pieces), rowTop)
    }

    static func stack(_ pieces: [NSView]) -> NSView {
        let view = TopDownView(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width,
                                             height: pieces.reduce(0) { $0 + $1.frame.height }))
        var top: CGFloat = 0
        for piece in pieces {
            piece.frame.origin = NSPoint(x: 0, y: top)
            view.addSubview(piece)
            top += piece.frame.height
        }
        return view
    }

    /// A view drawn into a 2× picture, laid out in an off-screen window first.
    static func snapshot(_ view: NSView, _ appearance: NSAppearance) -> NSImage {
        let size = view.frame.size
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = view
        view.frame = NSRect(origin: .zero, size: size)
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2),
                                         pixelsHigh: Int(size.height * 2), bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0) else { return NSImage() }
        rep.size = size
        appearance.performAsCurrentDrawingAppearance {
            if view is TopDownView {
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
                PanelDrawing.panelBackground(NSRect(origin: .zero, size: size))
                NSGraphicsContext.restoreGraphicsState()
            }
            view.cacheDisplay(in: view.bounds, to: rep)
        }
        let image = NSImage(size: size)
        image.addRepresentation(rep)
        return image
    }

    static func save(_ image: NSImage, to path: String) {
        let size = image.size
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2),
                                         pixelsHigh: Int(size.height * 2), bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}

// MARK: The made-up devices

struct Device {
    let name: String
    let kind: String     // "Mouse", "Keyboard", "Controller"
    let symbol: String
    let level: Double
    let charging: Bool
    let day: [Double?]   // 60 readings over the day; nil: not connected
}

enum Sample {
    static let end = Calendar.current.date(bySettingHour: 9, minute: 41, second: 0, of: Date()) ?? Date()

    static func drain(from start: Double, to finish: Double, off: ClosedRange<Int>? = nil) -> [Double?] {
        (0..<60).map { index in
            if let off, off.contains(index) { return nil }
            return start + (finish - start) * Double(index) / 59
        }
    }
    static let devices = [
        Device(name: "Magic Mouse", kind: "Mouse", symbol: "computermouse", level: 0.64, charging: false,
               day: drain(from: 0.78, to: 0.64)),
        Device(name: "Magic Keyboard", kind: "Keyboard", symbol: "keyboard", level: 0.18, charging: false,
               day: drain(from: 0.30, to: 0.18)),
        Device(name: "Wireless Controller", kind: "Controller", symbol: "gamecontroller", level: 0.40, charging: true,
               day: (0..<60).map { index -> Double? in
                   if index < 22 { return nil }                       // not connected in the morning
                   if index < 46 { return 0.62 - Double(index - 22) * 0.022 }
                   return 0.10 + Double(index - 46) * 0.023           // on its cable since
               }),
    ]

    /// One series per device, so each has its own gaps (a device connects and leaves on its own).
    static let charge: [GraphSeries] = devices.map { device in
        GraphSeries.sample(channels: 1, end: end) { fraction, _ in device.day[Int((fraction * 59).rounded())] }
    }
}

// MARK: The new pieces

/// A device's figures, coloured like the Mac's battery row: green while charging, red from 20%
/// down (the level macOS warns at), blue otherwise.
enum Devices {
    static func colour(_ device: Device) -> NSColor {
        device.charging ? Palette.charging : device.level <= 0.2 ? Palette.red : Palette.accent
    }

    static func state(_ device: Device) -> String {
        device.charging ? "Charging" : device.level <= 0.2 ? "Low: charge it soon" : "Bluetooth"
    }

    /// A row of its own (the second way).
    static func row(_ device: Device) -> RowSummary {
        var summary = RowSummary(value: "\(Int((device.level * 100).rounded()))%", detail: state(device), fraction: device.level)
        summary.iconColor = colour(device)
        summary.barColor = colour(device)
        return summary
    }

    /// The one "Devices" row: the lowest charge, and whose it is.
    static func summary(_ devices: [Device]) -> RowSummary {
        let lowest = devices.filter { !$0.charging }.min { $0.level < $1.level } ?? devices[0]
        var summary = RowSummary(value: "\(Int((lowest.level * 100).rounded()))%",
                                 detail: "\(devices.count) devices · lowest: \(lowest.kind.lowercased())", fraction: lowest.level)
        summary.iconColor = lowest.level <= 0.2 ? Palette.red : nil
        summary.barColor = colour(lowest)
        return summary
    }
}

/// The "Devices" panel: each device's charge, then all of them over the chosen time.
final class DevicesPanelMock: CardPanelView {
    init() { super.init(height: 36 + 166 + 8 + 104 + 10) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func drawContent() {
        let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
        drawTitle("Devices", detail: "3 connected")

        // Card 1: each device, its charge and what it is doing.
        var y: CGFloat = 36
        card(top: y, height: 166)
        for (index, device) in Sample.devices.enumerated() {
            let top = y + 10 + CGFloat(index) * 50
            let colour = Devices.colour(device)
            let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
                .applying(NSImage.SymbolConfiguration(paletteColors: [colour]))
            if let symbol = NSImage(systemSymbolName: device.symbol, accessibilityDescription: nil)?.withSymbolConfiguration(config) {
                symbol.draw(in: NSRect(x: left + (18 - symbol.size.width) / 2, y: top + (18 - symbol.size.height) / 2,
                                       width: symbol.size.width, height: symbol.size.height))
            }
            PanelDrawing.text(device.name, x: left + 26, y: top, font: PanelDrawing.labelFont, color: ink)
            PanelDrawing.text("\(Int((device.level * 100).rounded()))%", x: right, y: top, font: PanelDrawing.numberFont,
                              color: ink, align: .right)
            PanelDrawing.bar(NSRect(x: left + 26, y: top + 21, width: contentWidth - 26, height: 5), fraction: device.level,
                             track: Palette.empty, fill: colour)
            PanelDrawing.text(Devices.state(device) + (device.charging ? "" : " · \(device.kind)"), x: left + 26, y: top + 29,
                              font: PanelDrawing.captionFont, color: device.level <= 0.2 && !device.charging ? Palette.red : ink2)
        }

        // Card 2: their charge over the chosen time (the same switch as the other graphs). A gap:
        // the device wasn't connected.
        y += 166 + 8
        card(top: y, height: 104)
        drawHeading("Charge", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        let range = GraphRange.current, now = GraphClock.now()
        let colours = [Palette.accent, Palette.second, Palette.third]
        let chart = NSRect(x: left, y: y + 32, width: contentWidth, height: 44)
        for (index, series) in Sample.charge.enumerated() {
            PanelDrawing.timeLines(series.shown(range, now: now), channels: [(0, colours[index])], range: range,
                                   now: now, in: chart, wash: .clear, baseline: .separatorColor)
        }
        drawLegend(Sample.devices.enumerated().map { ($0.element.kind, colours[$0.offset]) }, y: y + 83)
    }
}

// MARK: The sheet

struct Sheet {
    let appearance: NSAppearance
    let oneRow: NSImage
    let devicesRowTop: CGFloat
    let panel: NSImage
    let eachRow: NSImage

    private static let margin: CGFloat = 40
    private static let gap: CGFloat = 64
    private static let headingHeight: CGFloat = 150

    func image() -> NSImage {
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let column1 = Self.margin
        let panelX = column1 + oneRow.size.width + 3
        let column2 = panelX + panel.size.width + Self.gap
        let top = Self.margin + Self.headingHeight
        let size = NSSize(width: column2 + eachRow.size.width + Self.margin,
                          height: top + max(devicesRowTop + panel.size.height, oneRow.size.height, eachRow.size.height) + Self.margin)
        return NSImage(size: size, flipped: true) { rect in
            appearance.performAsCurrentDrawingAppearance {
                NSColor(hex: dark ? 0x141416 : 0xdfe2e7).setFill()
                rect.fill()

                heading("1 · One Devices row under Battery (my pick)",
                        note: "The row shows the lowest charge among your devices, and whose it is: red from 20% down, the level macOS warns at. Its panel lists each device with its charge and what it is doing, then all of them over the chosen time (the same switch as the other graphs; a gap is a time the device wasn't connected). It shows on any Mac with such a device, the Mac Studio too, and hides when none is connected.",
                        x: column1, y: Self.margin, width: panelX + panel.size.width - column1)
                frame(oneRow, at: NSPoint(x: column1, y: top), dark: dark)
                frame(panel, at: NSPoint(x: panelX, y: top + devicesRowTop), dark: dark)

                heading("2 · Or a row for each device",
                        note: "Every device gets its own row under Battery, in the same colours: green while charging, red from 20% down. Easier to see at a glance, but the menu grows by a row per device, and rows come and go as devices connect.",
                        x: column2, y: Self.margin, width: eachRow.size.width)
                frame(eachRow, at: NSPoint(x: column2, y: top), dark: dark)
            }
            return true
        }
    }

    private func heading(_ title: String, note: String, x: CGFloat, y: CGFloat, width: CGFloat) {
        NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 17, weight: .bold), .foregroundColor: NSColor.labelColor,
        ]).draw(at: NSPoint(x: x, y: y))
        NSAttributedString(string: note, attributes: [
            .font: NSFont.systemFont(ofSize: 12.5), .foregroundColor: NSColor.secondaryLabelColor,
        ]).draw(with: NSRect(x: x, y: y + 28, width: width, height: Self.headingHeight - 34),
                options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
    }

    private func frame(_ image: NSImage, at origin: NSPoint, dark: Bool) {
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
        (dark ? NSColor.white.withAlphaComponent(0.14) : NSColor.black.withAlphaComponent(0.12)).setStroke()
        let border = NSBezierPath(roundedRect: rect.insetBy(dx: 0.25, dy: 0.25), xRadius: 10, yRadius: 10)
        border.lineWidth = 0.5
        border.stroke()
    }
}

/// A plain container whose y axis runs downward, for stacking menu pieces.
final class TopDownView: NSView {
    override var isFlipped: Bool { true }
}
