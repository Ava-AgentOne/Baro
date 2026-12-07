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

        // Card 2: usage over the last 2 minutes.
        y += 158 + 8
        card(top: y, height: 84)
        drawHeading("Last 2 minutes", y: y + 10)
        let chart = NSRect(x: left, y: y + 30, width: contentWidth, height: 44)
        PanelDrawing.lines([(module.history.values, Palette.accent)], slots: module.history.capacity, in: chart,
                           wash: Palette.wash, baseline: .separatorColor)
        let use = module.history.values
        drawHover(over: chart, layout: .line, slots: module.history.capacity, times: module.history.times) { index in
            "Usage \(Format.percent(use[index]))"
        }

        // Card 3: memory. Apple chips share one memory between CPU and GPU.
        y += 84 + 8
        card(top: y, height: 58)
        PanelDrawing.labelValue("Memory in use", Format.memory(module.memoryInUse), left: left, right: right, y: y + 10)
        PanelDrawing.labelValue("Memory set aside", Format.memory(module.memorySetAside), left: left, right: right, y: y + 32)
    }
}
