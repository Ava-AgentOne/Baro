import AppKit

/// The SSD side panel, in the RAM panel's thin, card style (2026-12-05): used space and
/// temperature, read and write speed over 2 minutes, and the apps using the disk most.
final class SSDPanelView: CardPanelView {
    private weak var module: StorageModule?

    init(module: StorageModule) {
        self.module = module
        super.init(height: 594)
        module.onAppsUpdated = { [weak self] in self?.needsDisplay = true }
    }

    required init?(coder: NSCoder) {
        fatalError("Panels are built in code")
    }

    override func drawContent() {
        guard let module, let disk = module.snapshot, disk.total > 0 else {
            PanelDrawing.text("Reading…", x: left, y: 14, font: PanelDrawing.bodyFont, color: .secondaryLabelColor)
            return
        }
        let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
        let total = Double(disk.total)
        drawTitle("SSD", detail: "\(disk.name) · \(Format.diskSize(disk.total))")

        // Card 1: used, purgeable and free space, temperature, and the SSD's own health report.
        var y: CGFloat = 36
        card(top: y, height: 262)
        drawDial(top: y + 10, value: Format.percent(Double(disk.used) / total), label: "Used",
                 sub: "\(Format.diskSize(disk.used)) of \(Format.diskSize(disk.total))",
                 parts: [(Double(disk.used) / total, Palette.accent), (Double(disk.purgeable) / total, Palette.second)])
        let amounts: [(String, Int64, NSColor, Bool)] = [
            ("Used", disk.used, Palette.accent, false), ("Purgeable", disk.purgeable, Palette.second, false),
            ("Free", disk.free, ink2, true),
        ]
        for (index, amount) in amounts.enumerated() {
            let rowY = y + 128 + CGFloat(index) * 20
            PanelDrawing.dot(x: left, centerY: rowY + 8, color: amount.2, ring: amount.3)
            PanelDrawing.text(amount.0, x: left + 15, y: rowY, font: PanelDrawing.smallFont, color: ink)
            PanelDrawing.text(Format.diskSize(amount.1), x: right, y: rowY, font: PanelDrawing.numberFont, color: ink, align: .right)
        }
        drawTemperature(module.temperature, y: y + 194)
        if let health = module.health {
            // Health is what the drive itself reports: 100% minus its wear. Amber below 50%,
            // red below 20% or when the drive raises a warning.
            let dot = health.criticalWarning || health.health < 20 ? Palette.red
                : health.health < 50 ? Palette.amber : Palette.accent
            PanelDrawing.labelValue("Health", "\(health.health)%", left: left, right: right, y: y + 214, dot: dot)
            PanelDrawing.labelValue("Data written", Format.diskSize(Int64(health.bytesWritten)), left: left, right: right, y: y + 234)
        } else {
            PanelDrawing.labelValue("Health", module.processes.lastUpdate == nil ? "Reading…" : "Not reported",
                                    left: left, right: right, y: y + 214)
        }

        // Card 2: read and write speed over the last 2 minutes.
        y += 262 + 8
        card(top: y, height: 116)
        drawHeading("Read and write, last 2 minutes", y: y + 10)
        let chart = NSRect(x: left, y: y + 30, width: contentWidth, height: 56)
        PanelDrawing.mirroredBars(up: module.readHistory.values, down: module.writeHistory.values,
                                  slots: module.readHistory.capacity, in: chart,
                                  upColor: Palette.accent, downColor: Palette.second,
                                  middle: .separatorColor, floor: 1_000_000)
        let reads = module.readHistory.values, writes = module.writeHistory.values
        let xs = Self.positions(.bars, rect: chart, slots: module.readHistory.capacity, count: reads.count)
        drawHover(over: chart, xs: xs, times: module.readHistory.times) { index in
            "Read \(Format.rate(reads[index])) · Write \(Format.rate(index < writes.count ? writes[index] : 0))"
        }
        PanelDrawing.dot(x: left, centerY: y + 99, color: Palette.accent)
        PanelDrawing.text("Read \(Format.rate(module.readRate))", x: left + 13, y: y + 92,
                          font: PanelDrawing.captionFont, color: ink2)
        let writeWidth = PanelDrawing.text("Write \(Format.rate(module.writeRate))", x: right, y: y + 92,
                                           font: PanelDrawing.captionFont, color: ink2, align: .right)
        PanelDrawing.dot(x: right - writeWidth - 13, centerY: y + 99, color: Palette.second)

        // Card 3: the apps reading and writing the most.
        y += 116 + 8
        card(top: y, height: 154)
        drawHeading("Busiest apps", y: y + 10, detail: "read + write")
        let apps = module.busiestApps
        if apps.isEmpty {
            let note = module.processes.lastUpdate == nil ? "Reading…" : "No disk activity right now"
            PanelDrawing.text(note, x: left, y: y + 32, font: PanelDrawing.bodyFont, color: ink2)
        }
        for (index, app) in apps.enumerated() {
            PanelDrawing.appRow(app, value: Format.rate(app.diskRead + app.diskWrite), x: left,
                                y: y + 30 + CGFloat(index) * 24, width: contentWidth)
        }
    }
}
