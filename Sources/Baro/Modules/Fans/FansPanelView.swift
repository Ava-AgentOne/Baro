import AppKit

/// The Fans side panel (2026-12-08, pictures: Design/fans): the speed now with each fan against
/// its own top speed, the fans' average speed over the chosen time, and the CPU and GPU
/// temperatures that drive them.
final class FansPanelView: CardPanelView {
    private weak var module: FansModule?
    private let fanCount: Int

    init(module: FansModule) {
        self.module = module
        fanCount = max(1, module.fanCount)
        super.init(height: Self.height(fans: fanCount))
    }

    required init?(coder: NSCoder) {
        fatalError("Panels are built in code")
    }

    /// The dial, then a line for each fan.
    private static func firstCardHeight(_ fans: Int) -> CGFloat {
        134 + 22 * CGFloat(fans)
    }

    private static func height(fans: Int) -> CGFloat {
        36 + firstCardHeight(fans) + 8 + 104 + 8 + 58 + 10
    }

    override func drawContent() {
        guard let module else { return }
        let ink = NSColor.labelColor
        drawTitle("Fans", detail: module.countText)

        // Card 1: the speed now (the average where there are several), then each fan against its
        // own top speed.
        var y: CGFloat = 36
        let first = Self.firstCardHeight(fanCount)
        card(top: y, height: first)
        if module.isOff {
            drawDial(top: y + 10, value: "Off", label: "Resting", sub: "The Mac is cool enough", parts: [])
        } else {
            let average = fanCount > 1 ? "Average of \(fanCount) · " : ""
            drawDial(top: y + 10, value: Format.rpm(module.averageSpeed), label: "rpm",
                     sub: average + "\(Format.percent(module.share)) of top speed", parts: [(module.share, Palette.accent)])
        }
        let colors = [Palette.accent, Palette.third, Palette.second]
        for (index, fan) in module.fans.prefix(fanCount).enumerated() {
            let rowY = y + 130 + CGFloat(index) * 22
            PanelDrawing.dot(x: left, centerY: rowY + 8, color: colors[index % colors.count])
            PanelDrawing.text("Fan \(index + 1)", x: left + 15, y: rowY, font: PanelDrawing.smallFont, color: ink)
            let speed = fan.rpm == 0 ? "Off · up to \(Format.rpm(fan.top)) rpm" : "\(Format.rpm(fan.rpm)) of \(Format.rpm(fan.top)) rpm"
            PanelDrawing.text(speed, x: right, y: rowY, font: PanelDrawing.numberFont, color: ink, align: .right)
        }

        // Card 2: the speed over the chosen time (the switch: 5 minutes to a day), on a scale from
        // 0 to the top speed. One line: the fans' own lines lay on top of each other.
        y += first + 8
        card(top: y, height: 104)
        drawHeading("Speed", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        let range = GraphRange.current, now = GraphClock.now()
        let points = module.graph.shown(range, now: now)
        let top = max(module.topSpeed, 1)
        let scaled = points.map { GraphSeries.Point(time: $0.time, values: $0.values.map { $0 / top }) }
        let chart = NSRect(x: left, y: y + 32, width: contentWidth, height: 44)
        let xs = PanelDrawing.timeLines(scaled, channels: [(0, Palette.accent)], range: range, now: now, in: chart,
                                        wash: Palette.wash, baseline: .separatorColor)
        drawLegend([(fanCount > 1 ? "Average of \(fanCount)" : "Speed", Palette.accent)], y: y + 83)
        if let highest = points.compactMap({ $0.values.first }).max(), highest >= 1 {
            PanelDrawing.text("Highest \(Format.rpm(highest)) rpm", x: right, y: y + 83, font: PanelDrawing.captionFont,
                              color: .secondaryLabelColor, align: .right)
        }
        // The label goes below the graph, over the legend, so the switch stays in sight.
        drawHover(over: chart, xs: xs, times: points.map(\.time), labelBelow: true) { index in
            let speed = points[index].values[0]
            return speed < 1 ? "Off" : "Speed \(Format.rpm(speed)) rpm"
        }

        // Card 3: what makes them turn, as the CPU and GPU rows last read it.
        y += 104 + 8
        card(top: y, height: 58)
        for (index, part) in [("CPU temperature", module.cpuTemperature), ("GPU temperature", module.gpuTemperature)].enumerated() {
            PanelDrawing.labelValue(part.0, part.1.map { Format.celsius($0.average) } ?? "–", left: left, right: right,
                                    y: y + 10 + CGFloat(index) * 22, dot: part.1.map { Palette.heat(Heat.step($0.average)) })
        }
    }
}
