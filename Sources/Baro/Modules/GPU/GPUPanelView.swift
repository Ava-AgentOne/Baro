import AppKit

/// The GPU side panel, in the RAM panel's thin, card style (2026-12-05): usage dial and
/// temperature, use and temperature over the chosen time, and memory. No GPU speed: it can't be
/// read reliably on M5.
final class GPUPanelView: CardPanelView {
    private weak var module: GPUModule?

    init(module: GPUModule) {
        self.module = module
        super.init(height: 458)
    }

    required init?(coder: NSCoder) {
        fatalError("Panels are built in code")
    }

    override func drawContent() {
        guard let module else { return }
        var detail = module.chip
        if let cores = module.cores { detail += " · \(cores) cores" }
        drawTitle("GPU", detail: detail)

        // Card 1: usage and temperature.
        var y: CGFloat = 36
        card(top: y, height: 158)
        let average = module.recentAverage.map { "2-minute average \(Format.percent($0))" } ?? "Measuring the average…"
        drawDial(top: y + 10, value: Format.percent(module.utilization), label: "Usage", sub: average,
                 parts: [(module.utilization, Palette.accent)])
        drawTemperature(module.temperature, y: y + 128)

        // Card 2: use over the chosen time (the switch: 5 minutes to a day), and under it the
        // temperature (2026-12-08), on the same switch.
        y += 158 + 8
        card(top: y, height: 180)
        drawHeading("Use", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        let range = GraphRange.current, now = GraphClock.now()
        let points = module.graph.shown(range, now: now)
        let chart = NSRect(x: left, y: y + 32, width: contentWidth, height: 44)
        let xs = PanelDrawing.timeLines(points, channels: [(0, Palette.accent)], range: range, now: now, in: chart,
                                        wash: Palette.wash, baseline: .separatorColor)
        drawHover(over: chart, xs: xs, times: points.map(\.time)) { index in
            "Usage \(Format.percent(points[index].values[0]))"
        }

        drawHeading("Temperature", y: y + 86)
        let heatPoints = module.heatGraph.shown(range, now: now)
        let heatChart = NSRect(x: left, y: y + 108, width: contentWidth, height: 44)
        let heatXs = drawTemperatureGraph(heatPoints, colors: [Palette.accent], range: range, now: now, in: heatChart,
                                          missing: module.hasTemperature == false)
        drawLegend([("Now \(module.temperature.map { Format.celsius($0.average) } ?? "–")", Palette.accent)], y: y + 159)
        if let highest = heatPoints.compactMap({ $0.values.first }).max() {
            PanelDrawing.text("Highest \(Format.celsius(highest))", x: right, y: y + 159, font: PanelDrawing.captionFont,
                              color: .secondaryLabelColor, align: .right)
        }
        // Its label goes above it, over the heading: below, it would hang out of the card.
        drawHover(over: heatChart, xs: heatXs, times: heatPoints.map(\.time)) { index in
            "Temperature \(Format.celsius(heatPoints[index].values[0]))"
        }

        // Card 3: memory. Apple chips share one memory between CPU and GPU.
        y += 180 + 8
        card(top: y, height: 58)
        PanelDrawing.labelValue("Memory in use", Format.memory(module.memoryInUse), left: left, right: right, y: y + 10)
        PanelDrawing.labelValue("Memory set aside", Format.memory(module.memorySetAside), left: left, right: right, y: y + 32)
    }
}
