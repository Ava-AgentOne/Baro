import AppKit

/// The RAM side panel. Approved in Phase 1 (Design/phase1-canvas/Menu.dc.html), then changed
/// on request (2026-12-05): thinner, without the pressure dial (pressure stays in the menu row
/// and on the 10-minute line), each section on a raised card, on a solid panel background.
final class RAMPanelView: CardPanelView {
    private weak var module: MemoryModule?

    init(module: MemoryModule) {
        self.module = module
        super.init(height: 620)
        module.onAppsUpdated = { [weak self] in self?.needsDisplay = true }
    }

    required init?(coder: NSCoder) {
        fatalError("Panels are built in code")
    }

    override func drawContent() {
        guard let module, let memory = module.snapshot, memory.total > 0 else {
            PanelDrawing.text("Reading…", x: left, y: 14, font: PanelDrawing.bodyFont, color: .secondaryLabelColor)
            return
        }
        let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
        let total = Double(memory.total)
        drawTitle("RAM", detail: "\(Format.memorySize(memory.total)) in this Mac")

        // Card 1: the used dial, the four amounts, and pressure (moved here from the graph on
        // 2026-12-07, when the graph began to show memory used).
        var y: CGFloat = 36
        card(top: y, height: 238)
        drawDial(top: y + 10, value: Format.percent(Double(memory.used) / total), label: "Used",
                 sub: "\(Format.gigabytes(memory.used)) of \(Format.memorySize(memory.total))",
                 parts: [(Double(memory.app) / total, Palette.accent),
                         (Double(memory.wired) / total, Palette.second),
                         (Double(memory.compressed) / total, Palette.third)])
        let amounts: [(String, UInt64, NSColor, Bool)] = [
            ("App", memory.app, Palette.accent, false), ("Wired", memory.wired, Palette.second, false),
            ("Compressed", memory.compressed, Palette.third, false), ("Free", memory.free, ink2, true),
        ]
        for (index, amount) in amounts.enumerated() {
            let rowY = y + 128 + CGFloat(index) * 20
            PanelDrawing.dot(x: left, centerY: rowY + 8, color: amount.2, ring: amount.3)
            PanelDrawing.text(amount.0, x: left + 15, y: rowY, font: PanelDrawing.smallFont, color: ink)
            PanelDrawing.text(Format.memory(amount.1), x: right, y: rowY, font: PanelDrawing.numberFont, color: ink, align: .right)
        }
        let pressureDot = memory.pressureState == .critical ? Palette.red
            : memory.pressureState == .warning ? Palette.amber : Palette.accent
        PanelDrawing.labelValue("Pressure", "\(Format.percent(memory.pressure)) · \(memory.pressureState.rawValue)",
                                left: left, right: right, y: y + 212, dot: pressureDot)

        // Card 2: memory used over the chosen time (the switch: 5 minutes to a day).
        y += 238 + 8
        card(top: y, height: 84)
        drawHeading("Used", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        let range = GraphRange.current, now = GraphClock.now()
        let points = module.graph.shown(range, now: now)
        let chart = NSRect(x: left, y: y + 32, width: contentWidth - 34, height: 42)
        let xs = PanelDrawing.timeLines(points, channels: [(0, Palette.accent)], range: range, now: now, in: chart,
                                        wash: Palette.wash, baseline: .separatorColor)
        PanelDrawing.text(Format.percent(Double(memory.used) / total), x: right, y: y + 58,
                          font: PanelDrawing.captionBold, color: ink, align: .right)
        drawHover(over: chart, xs: xs, times: points.map(\.time)) { index in
            "Used \(Format.percent(points[index].values[0]))"
        }

        // Card 3: busiest apps by memory.
        y += 84 + 8
        card(top: y, height: 182)
        drawHeading("Busiest apps", y: y + 10)
        let apps = module.busiestApps
        if apps.isEmpty {
            PanelDrawing.text("Reading…", x: left, y: y + 32, font: PanelDrawing.bodyFont, color: ink2)
        }
        for (index, app) in apps.enumerated() {
            PanelDrawing.appRow(app, value: Format.memory(app.memory), x: left, y: y + 30 + CGFloat(index) * 24,
                                width: contentWidth)
        }

        // Card 4: swap.
        y += 182 + 8
        card(top: y, height: 46)
        PanelDrawing.text("Swap", x: left, y: y + 9, font: PanelDrawing.labelFont, color: ink)
        let swapText = memory.swapTotal > 0
            ? "\(Format.memory(memory.swapUsed)) of \(Format.memory(memory.swapTotal))" : "None in use"
        PanelDrawing.text(swapText, x: right, y: y + 9, font: PanelDrawing.smallFont, color: ink2, align: .right)
        let swapShare = memory.swapTotal > 0 ? Double(memory.swapUsed) / Double(memory.swapTotal) : 0
        PanelDrawing.bar(NSRect(x: left, y: y + 31, width: contentWidth, height: 4), fraction: swapShare,
                         track: Palette.track, fill: Palette.accent)
    }
}
