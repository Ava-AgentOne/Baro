import AppKit

/// The GPU side panel, in the RAM panel's thin, card style (2026-12-05): usage dial and
/// temperature, the last 2 minutes, and memory. No GPU speed: it can't be read reliably on M5.
final class GPUPanelView: CardPanelView {
    private weak var module: GPUModule?

    init(module: GPUModule) {
        self.module = module
        super.init(height: 362)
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

        // Card 2: use over the chosen time (the switch: 5 minutes to a day).
        y += 158 + 8
        card(top: y, height: 84)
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

        // Card 3: memory. Apple chips share one memory between CPU and GPU.
        y += 84 + 8
        card(top: y, height: 58)
        PanelDrawing.labelValue("Memory in use", Format.memory(module.memoryInUse), left: left, right: right, y: y + 10)
        PanelDrawing.labelValue("Memory set aside", Format.memory(module.memorySetAside), left: left, right: right, y: y + 32)
    }
}
