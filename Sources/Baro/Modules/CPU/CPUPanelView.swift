import AppKit

/// The CPU side panel, in the RAM panel's thin, card style (2026-12-05): usage dial and
/// temperature, use and temperature over the chosen time, the cores by group, the busiest apps,
/// load and uptime.
final class CPUPanelView: CardPanelView {
    private weak var module: CPUModule?
    private let groupCount: Int

    init(module: CPUModule) {
        self.module = module
        groupCount = max(1, module.groups.count)
        super.init(height: Self.height(groups: groupCount))
        module.onAppsUpdated = { [weak self] in self?.needsDisplay = true }
    }

    required init?(coder: NSCoder) {
        fatalError("Panels are built in code")
    }

    /// Each core group takes 48 points, with 8 between groups (a new chip may have three).
    private static func coresHeight(_ groups: Int) -> CGFloat {
        20 + CGFloat(groups) * 48 + CGFloat(groups - 1) * 8
    }

    private static func height(groups: Int) -> CGFloat {
        36 + 158 + 8 + 200 + 8 + coresHeight(groups) + 8 + 154 + 8 + 58 + 10
    }

    override func drawContent() {
        guard let module else { return }
        let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
        let coreCount = module.groups.reduce(0) { $0 + $1.cores }
        drawTitle("CPU", detail: "\(module.chip) · \(coreCount) cores")

        // Card 1: usage, split into user and system, and the temperature.
        var y: CGFloat = 36
        card(top: y, height: 158)
        drawDial(top: y + 10, value: Format.percent(module.total), label: "Usage",
                 sub: "User \(Format.percent(module.user)) · System \(Format.percent(module.system))",
                 parts: [(module.user, Palette.accent), (module.system, Palette.second)])
        drawTemperature(module.temperature, y: y + 128)

        // Card 2: user and system over the chosen time (the switch: 5 minutes to a day), and under
        // them the temperature (2026-12-08): one line per core group where the sensors are tied to
        // the groups, else one. One switch serves both graphs, which line up in time.
        y += 158 + 8
        card(top: y, height: 200)
        drawHeading("Use", y: y + 10)
        drawRangeSwitch(right: right, y: y + 8)
        let range = GraphRange.current, now = GraphClock.now()
        let points = module.graph.shown(range, now: now)
        let chart = NSRect(x: left, y: y + 32, width: contentWidth, height: 44)
        let xs = PanelDrawing.timeLines(points, channels: [(0, Palette.accent), (1, Palette.second)], range: range, now: now,
                                        in: chart, wash: Palette.wash, baseline: .separatorColor)
        drawLegend([("User \(Format.percent(module.user))", Palette.accent),
                    ("System \(Format.percent(module.system))", Palette.second)], y: y + 83)
        // The label goes below the graph, over the legend, so the switch stays in sight.
        drawHover(over: chart, xs: xs, times: points.map(\.time), labelBelow: true) { index in
            let values = points[index].values
            return "User \(Format.percent(values[0])) · System \(Format.percent(values.count > 1 ? values[1] : 0))"
        }

        drawHeading("Temperature", y: y + 106)
        let names = module.heatLineNames
        let colors = Array([Palette.accent, Palette.third, Palette.second].prefix(names.count))
        let heatPoints = module.heatGraph?.shown(range, now: now) ?? []
        let heatChart = NSRect(x: left, y: y + 128, width: contentWidth, height: 44)
        let heatXs = drawTemperatureGraph(heatPoints, colors: colors, range: range, now: now, in: heatChart,
                                          missing: module.hasTemperature == false)
        if names.count > 1 {
            let groups = module.temperature?.groups ?? []
            drawLegend(names.indices.map { index in
                let value = index < groups.count ? groups[index].map(Format.celsius) : nil
                return ("\(names[index]) \(value ?? "–")", colors[index])
            }, y: y + 179)
        } else {
            drawLegend([("Now \(module.temperature.map { Format.celsius($0.average) } ?? "–")", Palette.accent)], y: y + 179)
            if let highest = heatPoints.compactMap({ $0.values.first }).max() {
                PanelDrawing.text("Highest \(Format.celsius(highest))", x: right, y: y + 179, font: PanelDrawing.captionFont,
                                  color: .secondaryLabelColor, align: .right)
            }
        }
        // Its label goes above it, over the heading: below, it would hang out of the card.
        drawHover(over: heatChart, xs: heatXs, times: heatPoints.map(\.time)) { index in
            let values = heatPoints[index].values
            return values.indices.map { "\(names.count == values.count ? names[$0] : "Temperature") \(Format.celsius(values[$0]))" }
                .joined(separator: " · ")
        }

        // Card 3: every core, by group, each bar coloured by its own use (like the core-bars icon;
        // until 2026-12-05 both took the CPU temperature's colour and stayed orange).
        y += 200 + 8
        let coresHeight = Self.coresHeight(groupCount)
        card(top: y, height: coresHeight)
        for (index, cores) in module.coresByGroup.enumerated() {
            let top = y + 10 + CGFloat(index) * 56
            let name = index < module.groups.count ? module.groups[index].name : "Cores"
            let average = cores.isEmpty ? 0 : cores.reduce(0, +) / Double(cores.count)
            var figures = Format.percent(average)
            if index < module.groupSpeeds.count, let speed = module.groupSpeeds[index] {
                figures += " · " + Format.gigahertz(speed)
            }
            let figuresWidth = PanelDrawing.text(figures, x: right, y: top, font: PanelDrawing.captionBold, color: ink, align: .right)
            // "12 Performance": short enough to leave room for "10% · 1.47 GHz".
            PanelDrawing.text("\(cores.count) \(name)", x: left, y: top, font: PanelDrawing.captionBold, color: ink2,
                              maxWidth: contentWidth - figuresWidth - 8)
            PanelDrawing.coreBars(cores, x: left, y: top + 18, maxWidth: contentWidth, height: 30, color: Palette.severity, track: Palette.track)
        }

        // Card 4: the busiest apps, as a share of one core.
        y += coresHeight + 8
        card(top: y, height: 154)
        drawHeading("Busiest apps", y: y + 10, detail: "share of one core")
        let apps = module.busiestApps
        if apps.isEmpty {
            PanelDrawing.text(module.processes.lastUpdate == nil ? "Reading…" : "Measuring…", x: left, y: y + 32,
                              font: PanelDrawing.bodyFont, color: ink2)
        }
        for (index, app) in apps.enumerated() {
            PanelDrawing.appRow(app, value: Format.coreShare(app.cpu), x: left, y: y + 30 + CGFloat(index) * 24, width: contentWidth)
        }

        // Card 5: load and uptime.
        y += 154 + 8
        card(top: y, height: 58)
        let loads = SystemLoad.averages().map { String(format: "%.2f", $0) }.joined(separator: " · ")
        PanelDrawing.labelValue("Load", loads.isEmpty ? "–" : loads, left: left, right: right, y: y + 10)
        let uptime = SystemLoad.bootTime().map { Format.duration(Date().timeIntervalSince($0)) } ?? "–"
        PanelDrawing.labelValue("Up", uptime, left: left, right: right, y: y + 32)
    }
}
