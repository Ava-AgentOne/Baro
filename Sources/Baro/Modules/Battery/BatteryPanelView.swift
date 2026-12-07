import AppKit

/// The Battery side panel, as approved 2026-12-07 (Design/battery): the charge and what it is
/// doing, its temperature, the charge over the chosen time, where the power goes, health, and
/// the apps using the most energy.
final class BatteryPanelView: CardPanelView {
    private weak var module: BatteryModule?

    init(module: BatteryModule) {
        self.module = module
        super.init(height: 666)
        module.onDetailsUpdated = { [weak self] in self?.needsDisplay = true }
    }

    required init?(coder: NSCoder) {
        fatalError("Panels are built in code")
    }

    override func drawContent() {
        guard let module, let reading = module.reading else {
            PanelDrawing.text("Reading…", x: left, y: 14, font: PanelDrawing.bodyFont, color: .secondaryLabelColor)
            return
        }
        let ink2 = NSColor.secondaryLabelColor
        // The state is under the dial, so the title names the charger (or that there is none).
        let detail = reading.onPower ? reading.chargerWatts.map { "\($0)-W charger" } ?? "Charger" : "On battery"
        drawTitle("Battery", detail: detail)

        // Card 1: the charge, what it is doing, and how warm the battery is.
        var y: CGFloat = 36
        card(top: y, height: 158)
        drawDial(top: y + 10, value: Format.percent(reading.level), label: module.state,
                 sub: module.timeText.map { $0.replacingOccurrences(of: " to full", with: " until full") } ?? " ",
                 parts: [(reading.level, module.stateColor)])
        drawTemperature(module.temperature, y: y + 128)

        // Card 2: the charge over the chosen time (the same switch as the other graphs).
        y += 158 + 8
        card(top: y, height: 84)
        drawHeading("Charge", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        let range = GraphRange.current, now = GraphClock.now()
        let points = module.graph.shown(range, now: now)
        let chart = NSRect(x: left, y: y + 32, width: contentWidth, height: 42)
        let xs = PanelDrawing.timeLines(points, channels: [(0, Palette.accent)], range: range, now: now, in: chart,
                                        wash: Palette.wash, baseline: .separatorColor)
        drawHover(over: chart, xs: xs, times: points.map(\.time)) { index in
            "Charge \(Format.percent(points[index].values[0]))"
        }

        // Card 3: where the power goes.
        y += 84 + 8
        card(top: y, height: 96)
        drawHeading("Power", y: y + 10)
        func watts(_ value: Double?) -> String { value.map { String(format: "%.1f W", abs($0)) } ?? "–" }
        if reading.onPower {
            var charger = watts(reading.wattsIn)
            if let rating = reading.chargerWatts { charger += " of \(rating) W" }
            PanelDrawing.labelValue("From the charger", charger, left: left, right: right, y: y + 30)
        } else {
            PanelDrawing.labelValue("Charger", "Not connected", left: left, right: right, y: y + 30)
        }
        PanelDrawing.labelValue("This Mac uses", watts(reading.wattsUsed), left: left, right: right, y: y + 50)
        let flow = reading.batteryWatts ?? 0
        if flow > 0.05 {
            PanelDrawing.labelValue("Into the battery", watts(flow), left: left, right: right, y: y + 70, dot: Palette.charging)
        } else if flow < -0.05 {
            PanelDrawing.labelValue("From the battery", watts(flow), left: left, right: right, y: y + 70, dot: module.stateColor)
        } else {
            PanelDrawing.labelValue("Battery", "Resting", left: left, right: right, y: y + 70)
        }

        // Card 4: health. macOS suggests service once the battery holds less than 80% of new.
        y += 96 + 8
        card(top: y, height: 96)
        drawHeading("Health", y: y + 10)
        let maximum = reading.maximumCapacity
        PanelDrawing.labelValue("Maximum capacity", maximum.map { "\($0)%" } ?? "–", left: left, right: right, y: y + 30,
                                dot: maximum.map { $0 >= 80 ? Palette.accent : Palette.amber })
        var cycles = reading.cycles.map { Format.count($0) } ?? "–"
        if let design = reading.designCycles, reading.cycles != nil { cycles += " of \(Format.count(design))" }
        PanelDrawing.labelValue("Cycles", cycles, left: left, right: right, y: y + 50)
        PanelDrawing.labelValue("Condition", maximum.map { $0 >= 80 ? "Normal" : "Service recommended" } ?? "–",
                                left: left, right: right, y: y + 70)

        // Card 5: the apps using the most energy.
        y += 96 + 8
        card(top: y, height: 154)
        drawHeading("Using the most energy", y: y + 10)
        let apps = module.energy.busiestApps
        if apps.isEmpty {
            PanelDrawing.text(module.energy.lastUpdate == nil ? "Reading…" : "Measuring…", x: left, y: y + 32,
                              font: PanelDrawing.bodyFont, color: ink2)
        }
        for (index, app) in apps.enumerated() {
            PanelDrawing.appRow(app, value: Format.power(milliwatts: app.energy), x: left, y: y + 30 + CGFloat(index) * 24,
                                width: contentWidth)
        }
    }
}
