// Pictures for what was asked on 2026-12-08 (rule 1: pictures first): a Fans reading ("i like the
// fan no need for the NPU"). Nothing here is in the app yet. It is compiled together with Baro's own
// sources, so the menu, rows, cards, dial, graph, switch and hover label are the real ones; only the
// Fans pieces are drawn here. From the Baro folder:
//
//   swiftc -swift-version 5 -framework IOKit -o <scratch>/draw-fans \
//       $(find Sources/Baro -name '*.swift' ! -name main.swift) Design/fans/draw_fans_screens.swift
//   <scratch>/draw-fans Design/fans
//
// Writes fans-light.png and fans-dark.png. Every reading in them is made up, in the range this
// MacBook Pro's two fans report (off, or 1,350 up to 5,349 and 5,777 rpm).

import AppKit

@main
enum DrawFansScreens {
    static func main() {
        _ = NSApplication.shared
        // The switch shows "1h"; kept in memory only, so nothing is written to any settings.
        UserDefaults.standard.register(defaults: [Settings.Key.graphRange: GraphRange.hour.rawValue])
        GraphClock.fixed = Sample.end
        let folder = CommandLine.arguments.dropFirst().first ?? "."
        for (mode, name) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            guard let appearance = NSAppearance(named: name) else { continue }
            let (menu, rowTop) = menuView()
            let hover = SpeedCardMock()
            hover.renderHover = 0.6
            let sheet = Sheet(appearance: appearance, menu: snapshot(menu, appearance), fansRowTop: rowTop,
                              panel: snapshot(FansPanelMock(), appearance), states: snapshot(rowStates(), appearance),
                              hover: snapshot(hover, appearance))
            save(sheet.image(), to: "\(folder)/fans-\(mode).png")
        }
        print("Drawn into \(folder)")
    }

    /// Baro's real menu with a seventh row, Fans, above Battery (his change when he approved it), the pointer on it.
    static func menuView() -> (NSView, CGFloat) {
        var battery = RowSummary(value: "70%", detail: "Charging · 1:10 to full", fraction: 0.7)
        battery.icon = .symbol("battery.100percent.bolt")
        battery.iconColor = Palette.charging
        battery.barColor = Palette.charging
        let rows: [(String, RowIcon, RowSummary, Bool)] = [
            ("CPU", .symbol("cpu"), RowSummary(value: "41%", detail: "68° · 3.82 GHz", fraction: 0.41), false),
            ("RAM", .symbol("memorychip"), RowSummary(value: "66%", detail: "31.6 of 48 GB · pressure 20%", fraction: 0.66, alert: 0.2), false),
            ("SSD", .symbol("internaldrive"), RowSummary(value: "39%", detail: "554 GB free of 995 GB · 33°", fraction: 0.39), false),
            ("GPU", .drawn(.graphicsCard), RowSummary(value: "12%", detail: "49° · 1.2 GB in use", fraction: 0.12), false),
            ("Network", .symbol("network"), RowSummary(value: "1.2 MB/s", detail: "↑ 85 KB/s · Wi-Fi", fraction: 0.01), false),
            ("Fans", .symbol("fan"), Fans.row(2950, of: 5560), true),   // above Battery, his change
            ("Battery", .symbol("battery.100percent.bolt"), battery, false),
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

    /// The Fans row as it reads at rest, at work, and working hard.
    static func rowStates() -> NSView {
        stack([
            MenuRowView(title: "Fans", icon: .symbol("fan"), summary: Fans.row(0, of: 5560)),
            MenuRowView(title: "Fans", icon: .symbol("fan"), summary: Fans.row(2950, of: 5560)),
            MenuRowView(title: "Fans", icon: .symbol("fan"), summary: Fans.row(4380, of: 5560)),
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

/// The Fans row's figures: the two fans' average speed, and how close it is to their top speed
/// (the bar, blue, amber from 70%, red from 90%, like the other rows). "Off" when they have stopped.
enum Fans {
    static func row(_ rpm: Double, of top: Double) -> RowSummary {
        guard rpm > 0 else { return RowSummary(value: "Off", detail: "2 fans · resting, the Mac is cool", fraction: 0) }
        let share = rpm / top
        let detail = rpm <= 1460 ? "2 fans · their lowest speed" : "2 fans · \(Int((share * 100).rounded()))% of top speed"
        return RowSummary(value: "\(rpmText(rpm)) rpm", detail: detail, fraction: share)
    }

    static func rpmText(_ rpm: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: (rpm / 10).rounded() * 10)) ?? "\(Int(rpm))"
    }
}

// MARK: Made-up readings: an hour, the fans off, then a burst of work, then working again now

enum Sample {
    static let end = Calendar.current.date(bySettingHour: 9, minute: 41, second: 0, of: Date()) ?? Date()
    static let top = 5777.0   // the faster fan's top speed: the graph's scale

    /// One fan over the hour (one value a minute): off, the lowest speed, a burst, back down, work now.
    static func fan(lowest: Double, burst: Double, now: Double, wobble: Double) -> [Double] {
        (0..<60).map { minute -> Double in
            let m = Double(minute)
            switch minute {
            case 0..<21: return 0
            case 21..<26: return lowest
            case 26..<33: return lowest + (burst - lowest) * (m - 25) / 7
            case 33..<38: return burst + wobble * sin(m * 1.7)
            case 38..<45: return burst - (burst - lowest) * (m - 37) / 7
            case 45..<53: return lowest
            default: return lowest + (now - lowest) * (m - 52) / 7
            }
        }
    }
    static let fan1 = fan(lowest: 1350, burst: 3980, now: 2840, wobble: 40)
    static let fan2 = fan(lowest: 1460, burst: 4210, now: 3050, wobble: 50)

    /// The graph shows the two fans' average: their own lines lay on top of each other.
    static let average = zip(fan1, fan2).map { ($0 + $1) / 2 }
    static let speeds: GraphSeries = GraphSeries.sample(channels: 1, end: end) { fraction, _ in
        average[Int((fraction * 59).rounded())]
    }
}

// MARK: The proposed panel

extension CardPanelView {
    /// The speed graph's card: the fans' average speed over the chosen time, on a scale from 0 to the
    /// top speed, with the same switch as the other graphs. 104 points.
    func drawSpeedCard(top y: CGFloat) {
        card(top: y, height: 104)
        drawHeading("Speed", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        let range = GraphRange.current, now = GraphClock.now()
        let points = Sample.speeds.shown(range, now: now)
        let scaled = points.map { GraphSeries.Point(time: $0.time, values: $0.values.map { $0 / Sample.top }) }
        let chart = NSRect(x: left, y: y + 32, width: contentWidth, height: 44)
        let xs = PanelDrawing.timeLines(scaled, channels: [(0, Palette.accent)], range: range, now: now,
                                        in: chart, wash: Palette.wash, baseline: .separatorColor)
        drawLegend([("Average of 2", Palette.accent)], y: y + 83)
        let highest = points.compactMap { $0.values.first }.max() ?? 0
        PanelDrawing.text("Highest \(Fans.rpmText(highest)) rpm", x: right, y: y + 83, font: PanelDrawing.captionFont,
                          color: .secondaryLabelColor, align: .right)
        drawHover(over: chart, xs: xs, times: points.map(\.time), labelBelow: true) { index in
            let speed = points[index].values[0]
            return speed == 0 ? "Off" : "Speed \(Fans.rpmText(speed)) rpm"
        }
    }
}

final class FansPanelMock: CardPanelView {
    init() { super.init(height: 410) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func drawContent() {
        let ink = NSColor.labelColor
        drawTitle("Fans", detail: "2 fans")

        // Card 1: the speed now, then each fan against its own top speed.
        var y: CGFloat = 36
        card(top: y, height: 178)
        drawDial(top: y + 10, value: "2,950", label: "rpm", sub: "Average of 2 · 53% of top speed",
                 parts: [(0.53, Palette.accent)])
        for (index, fan) in [("Fan 1", "2,840 of 5,350 rpm", Palette.accent), ("Fan 2", "3,050 of 5,780 rpm", Palette.third)].enumerated() {
            let rowY = y + 130 + CGFloat(index) * 22
            PanelDrawing.dot(x: left, centerY: rowY + 8, color: fan.2)
            PanelDrawing.text(fan.0, x: left + 15, y: rowY, font: PanelDrawing.smallFont, color: ink)
            PanelDrawing.text(fan.1, x: right, y: rowY, font: PanelDrawing.numberFont, color: ink, align: .right)
        }

        // Card 2: the speed over the chosen time.
        y += 178 + 8
        drawSpeedCard(top: y)

        // Card 3: what makes them spin.
        y += 104 + 8
        card(top: y, height: 58)
        PanelDrawing.labelValue("CPU temperature", "68°", left: left, right: right, y: y + 10, dot: Palette.heat(Heat.step(68)))
        PanelDrawing.labelValue("GPU temperature", "49°", left: left, right: right, y: y + 32, dot: Palette.heat(Heat.step(49)))
    }
}

/// The speed card alone, the pointer resting on the burst.
final class SpeedCardMock: CardPanelView {
    init() { super.init(height: 124) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func drawContent() {
        drawSpeedCard(top: 10)
    }
}

// MARK: The sheet

struct Sheet {
    let appearance: NSAppearance
    let menu: NSImage
    let fansRowTop: CGFloat
    let panel: NSImage
    let states: NSImage
    let hover: NSImage

    private static let margin: CGFloat = 40
    private static let gap: CGFloat = 64
    private static let headingHeight: CGFloat = 136

    func image() -> NSImage {
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let column1 = Self.margin
        let panelX = column1 + menu.size.width + 3
        let column2 = panelX + panel.size.width + Self.gap
        let column2Width = max(states.size.width, 340)
        let top = Self.margin + Self.headingHeight
        let size = NSSize(width: column2 + column2Width + Self.margin,
                          height: max(top + fansRowTop + panel.size.height, top + menu.size.height) + Self.margin)
        return NSImage(size: size, flipped: true) { rect in
            appearance.performAsCurrentDrawingAppearance {
                NSColor(hex: dark ? 0x141416 : 0xdfe2e7).setFill()
                rect.fill()

                heading("Fans: a new row, above Battery",
                        note: "The row shows the fans' speed (the average of the two, in turns a minute) and how close they are to their top speed; \"Off\" when they have stopped, which on this MacBook is most of the time in light use. The panel: the speed now, each fan against its own top speed, the speed over the chosen time (the same switch as the other graphs), and the temperatures that drive them. Hidden on a Mac without fans. Baro only reads the fans; it never changes their speed.",
                        x: column1, y: Self.margin, width: panelX + panel.size.width - column1)
                frame(menu, at: NSPoint(x: column1, y: top), dark: dark)
                frame(panel, at: NSPoint(x: panelX, y: top + fansRowTop), dark: dark)

                heading("The row, and the graph",
                        note: "At rest, at work, and working hard: the bar turns amber from 70% of top speed and red from 90%, like the other rows. The graph shows the two fans' average (their own lines lay on top of each other); pointing at it shows the speed and the time.",
                        x: column2, y: Self.margin, width: column2Width)
                frame(states, at: NSPoint(x: column2, y: top), dark: dark)
                caption("Pointing at the graph", x: column2, y: top + states.size.height + 26)
                frame(hover, at: NSPoint(x: column2, y: top + states.size.height + 46), dark: dark)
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
