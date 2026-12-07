// Pictures for what was asked on 2026-12-07 (rule 1: pictures first): the graphs' new range
// switch (5 minutes to a day), the RAM graph showing memory used instead of pressure, and the
// Battery reading. Nothing here is in the app yet. It is compiled together with Baro's own
// sources, so the menu, rows, cards, dials, charts and app rows are the real ones; only the new
// pieces are drawn here. From the Baro folder:
//
//   swiftc -swift-version 5 -framework IOKit -o <scratch>/draw-battery \
//       $(find Sources/Baro -name '*.swift' ! -name main.swift) Design/battery/draw_battery_screens.swift
//   <scratch>/draw-battery Design/battery
//
// Writes battery-light.png and battery-dark.png. Every reading and app in them is made up.

import AppKit

@main
enum DrawBatteryScreens {
    static func main() {
        _ = NSApplication.shared
        let folder = CommandLine.arguments.dropFirst().first ?? "."
        for (mode, name) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            guard let appearance = NSAppearance(named: name) else { continue }
            let (menu, rowTop) = menuView()
            let sheet = Sheet(appearance: appearance,
                              ram: snapshot(RAMPanelMock(), appearance),
                              cpuCard: snapshot(CPUCardMock(), appearance),
                              networkCard: snapshot(NetworkCardMock(), appearance),
                              menu: snapshot(menu, appearance), batteryRowTop: rowTop,
                              battery: snapshot(BatteryPanelMock(), appearance),
                              states: snapshot(rowStates(), appearance))
            save(sheet.image(), to: "\(folder)/battery-\(mode).png")
        }
        print("Drawn into \(folder)")
    }

    /// Baro's real menu with a sixth row, Battery, the pointer on it.
    static func menuView() -> (NSView, CGFloat) {
        let rows: [(String, RowIcon, RowSummary, Bool)] = [
            ("CPU", .symbol("cpu"), RowSummary(value: "8%", detail: "41° · 1.62 GHz", fraction: 0.08), false),
            ("RAM", .symbol("memorychip"), RowSummary(value: "66%", detail: "31.6 of 48 GB · pressure 20%", fraction: 0.66, alert: 0.2), false),
            ("SSD", .symbol("internaldrive"), RowSummary(value: "39%", detail: "554 GB free of 995 GB · 31°", fraction: 0.39), false),
            ("GPU", .drawn(.graphicsCard), RowSummary(value: "4%", detail: "39° · 420 MB in use", fraction: 0.04), false),
            ("Network", .symbol("network"), RowSummary(value: "1.2 MB/s", detail: "↑ 85 KB/s · Wi-Fi", fraction: 0.01), false),
            ("Battery", .symbol("battery.100percent.bolt"), Battery.row(68, "Charging · 2:59 to full"), true),
        ]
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

    /// The Battery row as it reads in three moments.
    static func rowStates() -> NSView {
        stack([
            MenuRowView(title: "Battery", icon: .symbol("battery.100percent.bolt"), summary: Battery.row(68, "Charging · 2:59 to full")),
            MenuRowView(title: "Battery", icon: .symbol("battery.50percent"), summary: Battery.row(54, "On battery · 4:35 left")),
            MenuRowView(title: "Battery", icon: .symbol("battery.25percent"), summary: Battery.row(12, "On battery · 0:48 left")),
        ], rounded: true)
    }

    static func stack(_ pieces: [NSView], rounded: Bool = false) -> NSView {
        let view = TopDownView(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width,
                                             height: pieces.reduce(0) { $0 + $1.frame.height } + (rounded ? 12 : 0)))
        var top: CGFloat = rounded ? 6 : 0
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

/// The battery row's figures. The icon and the bar take the state's colour (his change when he
/// approved the picture): green on the charger, blue on battery, red from 20% down.
enum Battery {
    static func row(_ percent: Int, _ detail: String) -> RowSummary {
        let level = Double(percent) / 100
        let onCharger = detail.hasPrefix("Charging")
        let colour: NSColor = onCharger ? .systemGreen : level <= 0.2 ? Palette.red : Palette.accent
        var summary = RowSummary(value: "\(percent)%", detail: detail, fraction: level)
        summary.iconColor = colour
        summary.barColor = colour
        return summary
    }
}

// MARK: The new pieces

/// The proposed range switch: four small choices, the chosen one on a blue capsule.
func drawProposedSwitch(selected: Int, right: CGFloat, y: CGFloat) {
    let labels = ["5m", "1h", "12h", "1d"]
    let font = NSFont.systemFont(ofSize: 10, weight: .semibold)
    let cell: CGFloat = 25, height: CGFloat = 17
    let left = right - cell * CGFloat(labels.count)
    NSColor.labelColor.withAlphaComponent(0.07).setFill()
    NSBezierPath(roundedRect: NSRect(x: left, y: y, width: cell * CGFloat(labels.count), height: height),
                 xRadius: height / 2, yRadius: height / 2).fill()
    for (index, label) in labels.enumerated() {
        let slot = NSRect(x: left + CGFloat(index) * cell, y: y, width: cell, height: height)
        if index == selected {
            Palette.accent.setFill()
            NSBezierPath(roundedRect: slot.insetBy(dx: 1, dy: 1), xRadius: (height - 2) / 2, yRadius: (height - 2) / 2).fill()
        }
        let text = NSAttributedString(string: label, attributes: [
            .font: font, .foregroundColor: index == selected ? NSColor.white : NSColor.secondaryLabelColor,
        ])
        text.draw(at: NSPoint(x: slot.midX - text.size().width / 2, y: slot.minY + (height - text.size().height) / 2))
    }
}

/// Lines over a 0–1 scale that break where readings are missing (the Mac was asleep), with a
/// wash under the first and a grey word in the widest gap.
func drawGappedLines(_ series: [([Double?], NSColor)], in rect: NSRect, gapLabel: String? = nil) {
    NSColor.separatorColor.setFill()
    NSRect(x: rect.minX, y: rect.maxY - 0.5, width: rect.width, height: 1).fill()
    let inner = rect.insetBy(dx: 5, dy: 4)
    guard let count = series.first?.0.count, count > 1 else { return }
    let step = inner.width / CGFloat(count - 1)
    func point(_ index: Int, _ value: Double) -> NSPoint {
        NSPoint(x: inner.minX + CGFloat(index) * step, y: inner.maxY - CGFloat(min(1, max(0, value))) * inner.height)
    }
    for (number, (values, colour)) in series.enumerated() {
        var runs: [[NSPoint]] = [], run: [NSPoint] = []
        for (index, value) in values.enumerated() {
            if let value { run.append(point(index, value)) } else if !run.isEmpty { runs.append(run); run = [] }
        }
        if !run.isEmpty { runs.append(run) }
        for run in runs where run.count > 1 {
            if number == 0 {
                let area = NSBezierPath()
                area.move(to: NSPoint(x: run[0].x, y: inner.maxY))
                run.forEach { area.line(to: $0) }
                area.line(to: NSPoint(x: run[run.count - 1].x, y: inner.maxY))
                area.close()
                Palette.wash.setFill()
                area.fill()
            }
            let line = NSBezierPath()
            line.move(to: run[0])
            run.dropFirst().forEach { line.line(to: $0) }
            line.lineWidth = 2
            line.lineJoinStyle = .round
            line.lineCapStyle = .round
            colour.setStroke()
            line.stroke()
        }
        if number == 0, let last = runs.last?.last {
            colour.setFill()
            NSBezierPath(ovalIn: NSRect(x: last.x - 3.5, y: last.y - 3.5, width: 7, height: 7)).fill()
        }
    }
    // The word "asleep" in the middle of the longest stretch without readings.
    if let gapLabel, let values = series.first?.0 {
        var best = (start: 0, length: 0), start: Int?
        for index in 0...values.count {
            let missing = index < values.count && values[index] == nil
            if missing {
                if start == nil { start = index }
            } else if let s = start {
                if index - s > best.length { best = (s, index - s) }
                start = nil
            }
        }
        if best.length > 2 {
            let x = inner.minX + (CGFloat(best.start) + CGFloat(best.length - 1) / 2) * step
            PanelDrawing.text(gapLabel, x: x, y: inner.midY - 7, font: PanelDrawing.captionFont,
                              color: .tertiaryLabelColor, align: .center)
        }
    }
}

/// Made-up readings: a day with a night's sleep in it, an hour of steady memory use.
enum Sample {
    static func wave(_ count: Int, base: Double, swing: Double, seed: Double) -> [Double] {
        (0..<count).map { index in
            let i = Double(index)
            return max(0.01, base + swing * (0.6 * sin(i * 0.9 + seed) + 0.4 * sin(i * 0.23 + seed * 2)))
        }
    }

    /// 72 readings, one per 20 minutes; 9 to 26 are a night asleep.
    static let dayUser: [Double?] = wave(72, base: 0.12, swing: 0.07, seed: 1).enumerated().map { (index: Int, value: Double) -> Double? in
        if (9...26).contains(index) { return nil }
        return value + (index > 50 && index < 56 ? 0.25 : 0)
    }
    static let daySystem: [Double?] = wave(72, base: 0.04, swing: 0.02, seed: 2).enumerated().map { (index: Int, value: Double) -> Double? in
        (9...26).contains(index) ? nil : value
    }
    /// 60 readings, one a minute: memory used.
    static let hourUsed: [Double] = wave(60, base: 0.655, swing: 0.02, seed: 3).enumerated().map { (index: Int, value: Double) -> Double in
        value + (index > 38 ? 0.03 : 0)
    }
    /// 60 network readings, one a minute.
    static let hourDown: [Double] = (0..<60).map { index in
        let i = Double(index)
        var value = 220_000 + 120_000 * sin(i * 0.8)
        if (12...17).contains(index) { value = 9_500_000 + 1_500_000 * sin(i) }
        if (40...44).contains(index) { value = 3_800_000 }
        return max(30_000, value)
    }
    static let hourUp: [Double] = (0..<60).map { index in
        let i = Double(index)
        return max(8_000, 60_000 + 30_000 * sin(i * 1.1) + ((28...30).contains(index) ? 1_400_000 : 0))
    }
    /// The battery over a day: down while working, up on the charger, a gap asleep.
    static let dayCharge: [Double?] = (0..<72).map { index -> Double? in
        if (9...26).contains(index) { return nil }
        if index < 9 { return 0.92 - Double(index) * 0.025 }
        if index <= 40 { return min(1, 0.95 - Double(index - 27) * 0.022) }
        if index <= 58 { return 0.66 - Double(index - 41) * 0.018 }
        return min(0.98, 0.36 + Double(index - 58) * 0.024)
    }

    static func app(_ name: String, _ path: String) -> AppUsage {
        AppUsage(name: name, bundlePath: path, memory: 0, cpu: 0, diskRead: 0, diskWrite: 0)
    }
    static let safari = URL(fileURLWithPath: "/Applications/Safari.app").resolvingSymlinksInPath().path
}

// MARK: Panels as proposed

/// The RAM panel with its graph showing memory used (pressure moves into the first card).
final class RAMPanelMock: CardPanelView {
    init() { super.init(height: 620) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func drawContent() {
        let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
        drawTitle("RAM", detail: "48 GB in this Mac")
        var y: CGFloat = 36
        card(top: y, height: 238)
        drawDial(top: y + 10, value: "66%", label: "Used", sub: "31.6 of 48 GB",
                 parts: [(0.465, Palette.accent), (0.08, Palette.second), (0.113, Palette.third)])
        let amounts: [(String, String, NSColor, Bool)] = [
            ("App", "22.3 GB", Palette.accent, false), ("Wired", "3.8 GB", Palette.second, false),
            ("Compressed", "5.4 GB", Palette.third, false), ("Free", "16.5 GB", ink2, true),
        ]
        for (index, amount) in amounts.enumerated() {
            let rowY = y + 128 + CGFloat(index) * 20
            PanelDrawing.dot(x: left, centerY: rowY + 8, color: amount.2, ring: amount.3)
            PanelDrawing.text(amount.0, x: left + 15, y: rowY, font: PanelDrawing.smallFont, color: ink)
            PanelDrawing.text(amount.1, x: right, y: rowY, font: PanelDrawing.numberFont, color: ink, align: .right)
        }
        PanelDrawing.labelValue("Pressure", "20% · Normal", left: left, right: right, y: y + 212, dot: Palette.accent)

        y += 238 + 8
        card(top: y, height: 84)
        drawHeading("Used", y: y + 10)
        drawProposedSwitch(selected: 1, right: right, y: y + 8)
        let chart = NSRect(x: left, y: y + 32, width: contentWidth - 34, height: 42)
        PanelDrawing.lineChart(Sample.hourUsed, slots: 60, in: chart, color: Palette.accent, wash: Palette.wash,
                               baseline: .separatorColor)
        PanelDrawing.text("66%", x: right, y: y + 58, font: PanelDrawing.captionBold, color: ink, align: .right)

        y += 84 + 8
        card(top: y, height: 182)
        drawHeading("Busiest apps", y: y + 10)
        let apps: [(String, String, String)] = [
            ("Safari", Sample.safari, "3.2 GB"), ("Photos", "/System/Applications/Photos.app", "1.4 GB"),
            ("Mail", "/System/Applications/Mail.app", "820 MB"), ("Music", "/System/Applications/Music.app", "610 MB"),
            ("Notes", "/System/Applications/Notes.app", "334 MB"), ("Preview", "/System/Applications/Preview.app", "277 MB"),
        ]
        for (index, app) in apps.enumerated() {
            PanelDrawing.appRow(Sample.app(app.0, app.1), value: app.2, x: left, y: y + 30 + CGFloat(index) * 24, width: contentWidth)
        }

        y += 182 + 8
        card(top: y, height: 46)
        PanelDrawing.text("Swap", x: left, y: y + 9, font: PanelDrawing.labelFont, color: ink)
        PanelDrawing.text("4 MB of 1.0 GB", x: right, y: y + 9, font: PanelDrawing.smallFont, color: ink2, align: .right)
        PanelDrawing.bar(NSRect(x: left, y: y + 31, width: contentWidth, height: 5), fraction: 0.004,
                         track: Palette.empty, fill: Palette.accent)
    }
}

/// The CPU panel's graph card over a day, with a night asleep in it.
final class CPUCardMock: CardPanelView {
    init() { super.init(height: 124) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func draw(_ dirtyRect: NSRect) {   // the card alone, as a cut-out of the CPU panel
        let y: CGFloat = 10
        card(top: y, height: 104)
        drawHeading("Use", y: y + 10)
        drawProposedSwitch(selected: 3, right: right, y: y + 8)
        drawGappedLines([(Sample.dayUser, Palette.accent), (Sample.daySystem, Palette.second)],
                        in: NSRect(x: left, y: y + 32, width: contentWidth, height: 44), gapLabel: "asleep")
        let ink2 = NSColor.secondaryLabelColor
        PanelDrawing.dot(x: left, centerY: y + 90, color: Palette.accent)
        let userWidth = PanelDrawing.text("User 9%", x: left + 12, y: y + 83, font: PanelDrawing.captionFont, color: ink2)
        PanelDrawing.dot(x: left + 12 + userWidth + 14, centerY: y + 90, color: Palette.second)
        PanelDrawing.text("System 3%", x: left + 12 + userWidth + 26, y: y + 83, font: PanelDrawing.captionFont, color: ink2)
    }
}

/// The Network panel's first card over an hour: the switch shares the line under the graph.
final class NetworkCardMock: CardPanelView {
    init() { super.init(height: 170) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func draw(_ dirtyRect: NSRect) {
        let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
        let y: CGFloat = 10
        card(top: y, height: 150)
        let big = NSFont.monospacedDigitSystemFont(ofSize: 20, weight: .bold)
        for (x, arrow, word, value, colour) in [(left, "↓", "Download", "1.2 MB/s", Palette.accent),
                                                (centerX + 6, "↑", "Upload", "85 KB/s", Palette.second)] {
            let width = PanelDrawing.text(arrow, x: x, y: y + 10, font: PanelDrawing.captionBold, color: colour)
            PanelDrawing.text(word, x: x + width + 3, y: y + 10, font: PanelDrawing.captionBold, color: ink2)
            PanelDrawing.text(value, x: x, y: y + 26, font: big, color: ink)
        }
        PanelDrawing.mirroredBars(up: Sample.hourDown, down: Sample.hourUp, slots: 60,
                                  in: NSRect(x: left, y: y + 62, width: contentWidth, height: 56),
                                  upColor: Palette.accent, downColor: Palette.second, middle: .separatorColor, floor: 100_000)
        PanelDrawing.text("busiest ↓ 11 MB/s", x: left, y: y + 127, font: PanelDrawing.captionFont, color: ink2)
        drawProposedSwitch(selected: 1, right: right, y: y + 125)
    }
}

/// The proposed Battery panel.
final class BatteryPanelMock: CardPanelView {
    init() { super.init(height: 666) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func drawContent() {
        drawTitle("Battery", detail: "Charging · 20-W charger")

        // Card 1: the charge, what it is doing, and how warm it is.
        var y: CGFloat = 36
        card(top: y, height: 158)
        drawDial(top: y + 10, value: "68%", label: "Charging", sub: "2:59 until full", parts: [(0.68, NSColor.systemGreen)])
        drawTemperature(TemperatureReading(average: 31, hottest: 32, sensors: 3), y: y + 128)

        // Card 2: the charge over the chosen time, with the same switch as the other graphs.
        y += 158 + 8
        card(top: y, height: 84)
        drawHeading("Charge", y: y + 10)
        drawProposedSwitch(selected: 3, right: right, y: y + 8)
        drawGappedLines([(Sample.dayCharge, Palette.accent)], in: NSRect(x: left, y: y + 32, width: contentWidth, height: 42),
                        gapLabel: "asleep")

        // Card 3: where the power goes.
        y += 84 + 8
        card(top: y, height: 96)
        drawHeading("Power", y: y + 10)
        PanelDrawing.labelValue("From the charger", "18.2 W of 20 W", left: left, right: right, y: y + 30)
        PanelDrawing.labelValue("This Mac uses", "5.9 W", left: left, right: right, y: y + 50)
        PanelDrawing.labelValue("Into the battery", "12.3 W", left: left, right: right, y: y + 70, dot: NSColor.systemGreen)

        // Card 4: health.
        y += 96 + 8
        card(top: y, height: 96)
        drawHeading("Health", y: y + 10)
        PanelDrawing.labelValue("Maximum capacity", "100%", left: left, right: right, y: y + 30, dot: Palette.accent)
        PanelDrawing.labelValue("Cycles", "47 of 1,000", left: left, right: right, y: y + 50)
        PanelDrawing.labelValue("Condition", "Normal", left: left, right: right, y: y + 70)

        // Card 5: the apps using the most energy.
        y += 96 + 8
        card(top: y, height: 154)
        drawHeading("Using the most energy", y: y + 10)
        let apps: [(String, String, String)] = [
            ("Safari", Sample.safari, "640 mW"), ("Photos", "/System/Applications/Photos.app", "310 mW"),
            ("Music", "/System/Applications/Music.app", "120 mW"), ("Mail", "/System/Applications/Mail.app", "40 mW"),
            ("Messages", "/System/Applications/Messages.app", "12 mW"),
        ]
        for (index, app) in apps.enumerated() {
            PanelDrawing.appRow(Sample.app(app.0, app.1), value: app.2, x: left, y: y + 30 + CGFloat(index) * 24, width: contentWidth)
        }
    }
}

// MARK: The sheet

struct Sheet {
    let appearance: NSAppearance
    let ram: NSImage
    let cpuCard: NSImage
    let networkCard: NSImage
    let menu: NSImage
    let batteryRowTop: CGFloat
    let battery: NSImage
    let states: NSImage

    private static let margin: CGFloat = 40
    private static let gap: CGFloat = 64
    private static let headingHeight: CGFloat = 118

    func image() -> NSImage {
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let column1 = Self.margin
        let column1b = column1 + ram.size.width + 24
        let column2 = column1b + cpuCard.size.width + Self.gap
        let batteryX = column2 + menu.size.width + 3
        let top = Self.margin + Self.headingHeight
        let size = NSSize(width: batteryX + battery.size.width + Self.margin,
                          height: top + batteryRowTop + battery.size.height + Self.margin)
        return NSImage(size: size, flipped: true) { rect in
            appearance.performAsCurrentDrawingAppearance {
                NSColor(hex: dark ? 0x141416 : 0xdfe2e7).setFill()
                rect.fill()

                heading("1 · Graphs: how far back",
                        note: "Each graph gets a switch: 5 minutes, 1 hour, 12 hours or a day (not the SSD's, as asked); its heading says what the graph shows, the switch how far back. One choice serves every graph and is remembered. Baro keeps a day of readings and saves them, so a restart or an update doesn't empty the graphs; a gap is a time the Mac was asleep. The RAM graph now shows memory used; pressure moves into the card above it.",
                        x: column1, width: column1b + cpuCard.size.width - column1)
                frame(ram, at: NSPoint(x: column1, y: top), dark: dark)
                caption("CPU over a day", x: column1b, y: top)
                frame(cpuCard, at: NSPoint(x: column1b, y: top + 20), dark: dark)
                caption("Network over an hour", x: column1b, y: top + 20 + cpuCard.size.height + 18)
                frame(networkCard, at: NSPoint(x: column1b, y: top + 40 + cpuCard.size.height + 18), dark: dark)

                heading("2 · Battery (MacBooks only)",
                        note: "A sixth row: the charge, then charging or the time left. Its icon and bar are green on the charger, blue on battery, and red from 20% down. The panel: charge and time left, the battery's temperature, the charge over the chosen time, where the power goes, health, and the apps using the most energy. Hidden on a Mac without a battery. Not in the menu bar: say if you want the charge beside the icon too.",
                        x: column2, width: batteryX + battery.size.width - column2)
                frame(menu, at: NSPoint(x: column2, y: top), dark: dark)
                frame(battery, at: NSPoint(x: batteryX, y: top + batteryRowTop), dark: dark)
                caption("The row while charging, on battery, and nearly empty", x: column2, y: top + menu.size.height + 24)
                frame(states, at: NSPoint(x: column2, y: top + menu.size.height + 44), dark: dark)
            }
            return true
        }
    }

    private func heading(_ title: String, note: String, x: CGFloat, width: CGFloat) {
        NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 17, weight: .bold), .foregroundColor: NSColor.labelColor,
        ]).draw(at: NSPoint(x: x, y: Self.margin))
        NSAttributedString(string: note, attributes: [
            .font: NSFont.systemFont(ofSize: 12.5), .foregroundColor: NSColor.secondaryLabelColor,
        ]).draw(with: NSRect(x: x, y: Self.margin + 28, width: width, height: Self.headingHeight - 34),
                options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
    }

    private func caption(_ text: String, x: CGFloat, y: CGFloat) {
        NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold), .foregroundColor: NSColor.secondaryLabelColor,
        ]).draw(at: NSPoint(x: x + 2, y: y))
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
