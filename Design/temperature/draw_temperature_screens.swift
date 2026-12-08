// Pictures for what was asked on 2026-12-08 (rule 1: pictures first): a temperature graph in the
// CPU and GPU panels. Nothing here is in the app yet. It is compiled together with Baro's own
// sources, so the cards, dials, graphs, switch and hover label are the real ones; only the new
// pieces are drawn here. From the Baro folder:
//
//   swiftc -swift-version 5 -framework IOKit -o <scratch>/draw-temperature \
//       $(find Sources/Baro -name '*.swift' ! -name main.swift) Design/temperature/draw_temperature_screens.swift
//   <scratch>/draw-temperature Design/temperature
//
// Writes temperature-light.png and temperature-dark.png. Every reading and app in them is made up.

import AppKit

@main
enum DrawTemperatureScreens {
    static func main() {
        _ = NSApplication.shared
        // The switch shows "1h"; kept in memory only, so nothing is written to any settings.
        UserDefaults.standard.register(defaults: [Settings.Key.graphRange: GraphRange.hour.rawValue])
        GraphClock.fixed = Sample.end
        let folder = CommandLine.arguments.dropFirst().first ?? "."
        for (mode, name) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            guard let appearance = NSAppearance(named: name) else { continue }
            let hover = HoverCardMock()
            hover.renderHover = 0.715
            let sheet = Sheet(appearance: appearance,
                              cpu: snapshot(CPUPanelMock(), appearance),
                              gpu: snapshot(GPUPanelMock(), appearance),
                              hover: snapshot(hover, appearance),
                              ownCard: snapshot(OwnCardMock(), appearance))
            save(sheet.image(), to: "\(folder)/temperature-\(mode).png")
        }
        print("Drawn into \(folder)")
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

// MARK: Made-up readings: an hour with a burst of CPU work and, earlier, some GPU work

enum Sample {
    static let end = Calendar.current.date(bySettingHour: 9, minute: 41, second: 0, of: Date()) ?? Date()
    static let minutes = 0..<60

    static let user: [Double] = minutes.map { index in
        let i = Double(index)
        if (34...44).contains(index) { return 0.66 + 0.06 * sin(i * 1.3) }
        return max(0.03, 0.09 + 0.03 * sin(i * 0.7) + 0.02 * sin(i * 1.9) + ((14...16).contains(index) ? 0.14 : 0))
    }
    static let system: [Double] = minutes.map { 0.03 + 0.1 * user[$0] + 0.008 * sin(Double($0) * 1.1) }
    static let gpuUse: [Double] = minutes.map { index in
        let i = Double(index)
        if (10...19).contains(index) { return 0.52 + 0.05 * sin(i) }
        return max(0.01, 0.04 + 0.02 * sin(i * 0.9) + ((34...44).contains(index) ? 0.07 : 0))
    }

    /// A temperature that moves part of the way towards where the load would take it each minute.
    static func warming(_ load: [Double], base: Double, rise: Double, pace: Double) -> [Double] {
        var now = base + rise * load[0]
        return load.enumerated().map { index, value in
            now += (base + rise * value - now) * pace
            return now + 0.4 * sin(Double(index) * 1.7)
        }
    }
    static let busy = minutes.map { user[$0] + system[$0] }
    static let superCores = warming(busy, base: 46, rise: 52, pace: 0.55)
    static let performanceCores = warming(busy, base: 43, rise: 30, pace: 0.45)
    static let gpu: [Double] = zip(warming(gpuUse, base: 40, rise: 36, pace: 0.5), superCores).map { $0 + max(0, $1 - 52) * 0.18 }

    static func series(_ channels: [[Double]]) -> GraphSeries {
        GraphSeries.sample(channels: channels.count, end: end) { fraction, channel in
            channels[channel][Int((fraction * 59).rounded())]
        }
    }
    static let cpuUse = series([user, system])
    static let cpuHeat = series([superCores, performanceCores])
    static let gpuUseSeries = series([gpuUse])
    static let gpuHeat = series([gpu])

    static func app(_ name: String, _ path: String) -> AppUsage {
        AppUsage(name: name, bundlePath: path, memory: 0, cpu: 0, diskRead: 0, diskWrite: 0)
    }
    static let safari = URL(fileURLWithPath: "/Applications/Safari.app").resolvingSymlinksInPath().path
}

// MARK: The new piece: a temperature graph

/// The fixed scale: 30° at the bottom, 110° at the top.
enum HeatScale {
    static let low = 30.0, high = 110.0
    static func fraction(_ celsius: Double) -> Double { (celsius - low) / (high - low) }
}

extension CardPanelView {
    /// Temperatures over the chosen time on the fixed scale, one line per channel, with a dashed
    /// line at 80° (where the temperature dot turns amber). Returns where each reading sits (hover).
    @discardableResult
    func drawTemperatureGraph(_ series: GraphSeries, colors: [NSColor], in chart: NSRect) -> [CGFloat] {
        let range = GraphRange.current, now = GraphClock.now()
        let points = series.shown(range, now: now).map { point in
            GraphSeries.Point(time: point.time, values: point.values.map(HeatScale.fraction))
        }
        let inner = chart.insetBy(dx: 5, dy: 4)
        let guideY = (inner.maxY - CGFloat(HeatScale.fraction(80)) * inner.height).rounded() + 0.5
        let guide = NSBezierPath()
        guide.move(to: NSPoint(x: chart.minX, y: guideY))
        guide.line(to: NSPoint(x: chart.maxX - 22, y: guideY))
        guide.setLineDash([3, 3], count: 2, phase: 0)
        guide.lineWidth = 1
        Palette.amber.withAlphaComponent(0.7).setStroke()
        guide.stroke()
        PanelDrawing.text("80°", x: chart.maxX, y: guideY - 6.5, font: NSFont.systemFont(ofSize: 9, weight: .semibold),
                          color: Palette.amber, align: .right)
        return PanelDrawing.timeLines(points, channels: colors.enumerated().map { ($0.offset, $0.element) }, range: range,
                                      now: now, in: chart, wash: Palette.wash, baseline: .separatorColor)
    }

    /// "● Super 52°   ● Performance 47°" under a graph.
    func drawLegend(_ items: [(String, NSColor)], y: CGFloat) {
        var x = left
        for (text, color) in items {
            PanelDrawing.dot(x: x, centerY: y + 7, color: color)
            x += 12 + PanelDrawing.text(text, x: x + 12, y: y, font: PanelDrawing.captionFont, color: .secondaryLabelColor) + 14
        }
    }

    /// The CPU's graph card as proposed: use, then temperature, one switch for both. 200 points.
    func drawCPUGraphs(top y: CGFloat, hoverOnHeat: Bool) {
        card(top: y, height: 200)
        drawHeading("Use", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        let range = GraphRange.current, now = GraphClock.now()
        let use = NSRect(x: left, y: y + 32, width: contentWidth, height: 44)
        PanelDrawing.timeLines(Sample.cpuUse.shown(range, now: now), channels: [(0, Palette.accent), (1, Palette.second)],
                               range: range, now: now, in: use, wash: Palette.wash, baseline: .separatorColor)
        drawLegend([("User 9%", Palette.accent), ("System 4%", Palette.second)], y: y + 83)

        drawHeading("Temperature", y: y + 106)
        let heat = NSRect(x: left, y: y + 128, width: contentWidth, height: 44)
        let xs = drawTemperatureGraph(Sample.cpuHeat, colors: [Palette.accent, Palette.third], in: heat)
        drawLegend([("Super 52°", Palette.accent), ("Performance 47°", Palette.third)], y: y + 179)
        if hoverOnHeat {
            let points = Sample.cpuHeat.shown(range, now: now)
            drawHover(over: heat, xs: xs, times: points.map(\.time), labelBelow: true) { index in
                "Super \(Format.celsius(points[index].values[0])) · Performance \(Format.celsius(points[index].values[1]))"
            }
        }
    }
}

// MARK: Panels as proposed

final class CPUPanelMock: CardPanelView {
    init() { super.init(height: 772) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func drawContent() {
        drawTitle("CPU", detail: "Apple M5 Pro · 18 cores")
        var y: CGFloat = 36
        card(top: y, height: 158)
        drawDial(top: y + 10, value: "13%", label: "Usage", sub: "User 9% · System 4%",
                 parts: [(0.09, Palette.accent), (0.04, Palette.second)])
        drawTemperature(TemperatureReading(average: 49, hottest: 56, sensors: 63), y: y + 128)

        y += 158 + 8
        drawCPUGraphs(top: y, hoverOnHeat: false)

        y += 200 + 8
        card(top: y, height: 124)
        let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
        let groups: [(String, String, [Double])] = [
            ("6 Super", "4% · 1.31 GHz", [0.06, 0.03, 0.08, 0.02, 0.04, 0.02]),
            ("12 Performance", "15% · 1.47 GHz", [0.31, 0.22, 0.18, 0.12, 0.25, 0.09, 0.14, 0.11, 0.08, 0.13, 0.06, 0.07]),
        ]
        for (index, group) in groups.enumerated() {
            let top = y + 10 + CGFloat(index) * 56
            let width = PanelDrawing.text(group.1, x: right, y: top, font: PanelDrawing.captionBold, color: ink, align: .right)
            PanelDrawing.text(group.0, x: left, y: top, font: PanelDrawing.captionBold, color: ink2, maxWidth: contentWidth - width - 8)
            PanelDrawing.coreBars(group.2, x: left, y: top + 18, maxWidth: contentWidth, height: 30, color: Palette.severity, track: Palette.track)
        }

        y += 124 + 8
        card(top: y, height: 154)
        drawHeading("Busiest apps", y: y + 10, detail: "share of one core")
        let apps: [(String, String, String)] = [
            ("Safari", Sample.safari, "42%"), ("Photos", "/System/Applications/Photos.app", "18%"),
            ("Mail", "/System/Applications/Mail.app", "6%"), ("Music", "/System/Applications/Music.app", "4%"),
            ("Notes", "/System/Applications/Notes.app", "2%"),
        ]
        for (index, app) in apps.enumerated() {
            PanelDrawing.appRow(Sample.app(app.0, app.1), value: app.2, x: left, y: y + 30 + CGFloat(index) * 24, width: contentWidth)
        }

        y += 154 + 8
        card(top: y, height: 58)
        PanelDrawing.labelValue("Load", "2.14 · 2.31 · 2.47", left: left, right: right, y: y + 10)
        PanelDrawing.labelValue("Up", "3 days, 4 hours", left: left, right: right, y: y + 32)
    }
}

final class GPUPanelMock: CardPanelView {
    init() { super.init(height: 458) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func drawContent() {
        drawTitle("GPU", detail: "Apple M5 Pro · 20 cores")
        var y: CGFloat = 36
        card(top: y, height: 158)
        drawDial(top: y + 10, value: "4%", label: "Usage", sub: "2-minute average 5%", parts: [(0.04, Palette.accent)])
        drawTemperature(TemperatureReading(average: 42, hottest: 44, sensors: 42), y: y + 128)

        // Use, then temperature, one switch for both.
        y += 158 + 8
        card(top: y, height: 180)
        drawHeading("Use", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        let range = GraphRange.current, now = GraphClock.now()
        PanelDrawing.timeLines(Sample.gpuUseSeries.shown(range, now: now), channels: [(0, Palette.accent)], range: range,
                               now: now, in: NSRect(x: left, y: y + 32, width: contentWidth, height: 44),
                               wash: Palette.wash, baseline: .separatorColor)
        drawHeading("Temperature", y: y + 86)
        drawTemperatureGraph(Sample.gpuHeat, colors: [Palette.accent],
                             in: NSRect(x: left, y: y + 108, width: contentWidth, height: 44))
        drawLegend([("Now 42°", Palette.accent)], y: y + 159)
        PanelDrawing.text("Highest 61°", x: right, y: y + 159, font: PanelDrawing.captionFont,
                          color: .secondaryLabelColor, align: .right)

        y += 180 + 8
        card(top: y, height: 58)
        PanelDrawing.labelValue("Memory in use", "420 MB", left: left, right: right, y: y + 10)
        PanelDrawing.labelValue("Memory set aside", "1.1 GB", left: left, right: right, y: y + 32)
    }
}

/// The CPU's graph card alone, the pointer resting on the temperature graph.
final class HoverCardMock: CardPanelView {
    init() { super.init(height: 220) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func drawContent() {
        drawCPUGraphs(top: 10, hoverOnHeat: true)
    }
}

/// The other way: the temperature on a card of its own, with its own switch.
final class OwnCardMock: CardPanelView {
    init() { super.init(height: 236) }
    required init?(coder: NSCoder) { fatalError("Built in code") }

    override func drawContent() {
        let range = GraphRange.current, now = GraphClock.now()
        var y: CGFloat = 10
        card(top: y, height: 104)
        drawHeading("Use", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        PanelDrawing.timeLines(Sample.cpuUse.shown(range, now: now), channels: [(0, Palette.accent), (1, Palette.second)],
                               range: range, now: now, in: NSRect(x: left, y: y + 32, width: contentWidth, height: 44),
                               wash: Palette.wash, baseline: .separatorColor)
        drawLegend([("User 9%", Palette.accent), ("System 4%", Palette.second)], y: y + 83)

        y += 104 + 8
        card(top: y, height: 104)
        drawHeading("Temperature", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        drawTemperatureGraph(Sample.cpuHeat, colors: [Palette.accent, Palette.third],
                             in: NSRect(x: left, y: y + 32, width: contentWidth, height: 44))
        drawLegend([("Super 52°", Palette.accent), ("Performance 47°", Palette.third)], y: y + 83)
    }
}

// MARK: The sheet

struct Sheet {
    let appearance: NSAppearance
    let cpu: NSImage
    let gpu: NSImage
    let hover: NSImage
    let ownCard: NSImage

    private static let margin: CGFloat = 40
    private static let gap: CGFloat = 24
    private static let wideGap: CGFloat = 64
    private static let headingHeight: CGFloat = 136

    func image() -> NSImage {
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let column1 = Self.margin
        let column2 = column1 + cpu.size.width + Self.gap
        let column3 = column2 + gpu.size.width + Self.wideGap
        let column3Width: CGFloat = 300
        let top = Self.margin + Self.headingHeight
        let size = NSSize(width: column3 + column3Width + Self.margin, height: top + cpu.size.height + Self.margin)
        return NSImage(size: size, flipped: true) { rect in
            appearance.performAsCurrentDrawingAppearance {
                NSColor(hex: dark ? 0x141416 : 0xdfe2e7).setFill()
                rect.fill()

                heading("1 · Temperature under each Use graph (my pick)",
                        note: "The temperature graph sits under the use graph, in the same card: one switch serves both, and the two line up in time, so the heat follows the work. The CPU gets two lines, one per core group, since the Super and the Performance cores each have sensors of their own. The scale stays at 30–110°; the dashed line marks 80°, where the temperature dot turns amber.",
                        x: column1, y: Self.margin, width: column3 - Self.wideGap - column1)
                frame(cpu, at: NSPoint(x: column1, y: top), dark: dark)
                frame(gpu, at: NSPoint(x: column2, y: top), dark: dark)
                caption("Pointing at the graph shows both readings", x: column2, y: top + gpu.size.height + 26)
                frame(hover, at: NSPoint(x: column2, y: top + gpu.size.height + 46), dark: dark)

                heading("2 · Or a card of its own",
                        note: "The same graph on a separate card, with its own heading and switch (the two switches change together). It takes 30 points more.",
                        x: column3, y: Self.margin, width: column3Width)
                frame(ownCard, at: NSPoint(x: column3, y: top), dark: dark)

                heading("RAM: no temperature",
                        note: "On Apple chips the memory sits inside the chip's package, and macOS reports no temperature that is clearly the memory's. Seven unnamed sensors warm most under heavy memory traffic, but nothing says what they measure, so Baro doesn't guess.",
                        x: column3, y: top + ownCard.size.height + 34, width: column3Width)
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
