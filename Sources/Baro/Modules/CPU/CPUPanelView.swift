import AppKit

/// The CPU side panel, in the RAM panel's thin, card style (2026-12-05): usage dial and
/// temperature, the last 2 minutes, the cores by group, the busiest apps, load and uptime.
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
        36 + 158 + 8 + 84 + 8 + coresHeight(groups) + 8 + 154 + 8 + 58 + 10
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

        // Card 2: user and system over the last 2 minutes.
        y += 158 + 8
        card(top: y, height: 84)
        drawHeading("Last 2 minutes", y: y + 10)
        let systemWidth = PanelDrawing.text("System", x: right, y: y + 10, font: PanelDrawing.captionFont, color: ink2, align: .right)
        PanelDrawing.dot(x: right - systemWidth - 12, centerY: y + 17, color: Palette.second)
        let userRight = right - systemWidth - 20
        let userWidth = PanelDrawing.text("User", x: userRight, y: y + 10, font: PanelDrawing.captionFont, color: ink2, align: .right)
        PanelDrawing.dot(x: userRight - userWidth - 12, centerY: y + 17, color: Palette.accent)
        let chart = NSRect(x: left, y: y + 30, width: contentWidth, height: 44)
        PanelDrawing.lines([(module.userHistory.values, Palette.accent), (module.systemHistory.values, Palette.second)],
                           slots: module.userHistory.capacity, in: chart,
                           wash: Palette.wash, baseline: .separatorColor)
        let user = module.userHistory.values, system = module.systemHistory.values
        drawHover(over: chart, layout: .line, slots: module.userHistory.capacity, times: module.userHistory.times) { index in
            "User \(Format.percent(user[index])) · System \(Format.percent(index < system.count ? system[index] : 0))"
        }

        // Card 3: every core, by group, each bar coloured by its own use (like the core-bars icon;
        // until 2026-12-05 both took the CPU temperature's colour and stayed orange).
        y += 84 + 8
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
