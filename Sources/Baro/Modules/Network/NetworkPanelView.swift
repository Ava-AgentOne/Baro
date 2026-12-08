import AppKit

/// The Network side panel, as approved 2026-12-07 (Design/network): download and upload now and
/// over 2 minutes, the connection, and the apps using the network most. The Connection card
/// has more lines on Wi-Fi than on a cable, so the panel takes its height each time the menu
/// opens (`fitToContent`).
final class NetworkPanelView: CardPanelView {
    private weak var module: NetworkModule?
    private static let bigFont = NSFont.monospacedDigitSystemFont(ofSize: 20, weight: .bold)

    init(module: NetworkModule) {
        self.module = module
        super.init(height: Self.height(lines: Self.connectionLines(module).count))
        module.onDetailsUpdated = { [weak self] in self?.needsDisplay = true }
    }

    required init?(coder: NSCoder) {
        fatalError("Panels are built in code")
    }

    private static func height(lines: Int) -> CGFloat {
        36 + 150 + 8 + connectionCardHeight(lines: lines) + 8 + 154 + 10
    }

    private static func connectionCardHeight(lines: Int) -> CGFloat {
        36 + CGFloat(lines) * 20
    }

    override func fitToContent() {
        guard let module else { return }
        let height = Self.height(lines: Self.connectionLines(module).count)
        if abs(frame.height - height) > 0.5 { setFrameSize(NSSize(width: frame.width, height: height)) }
    }

    /// The Connection card's lines: label, value and an optional dot before the value.
    private static func connectionLines(_ module: NetworkModule) -> [(String, String, NSColor?)] {
        guard let connection = module.connection else { return [("Connection", "Not connected", nil)] }
        var lines: [(String, String, NSColor?)] = []
        if connection.kind == .wifi {
            let wifi = module.details.wifi
            let waiting = module.details.lastUpdate == nil ? "Reading…" : "–"
            lines.append(("Standard", wifi?.standard ?? waiting, nil))
            var band = wifi?.band ?? waiting
            if let channel = wifi?.channel { band += " · channel \(channel)" }
            lines.append(("Band", band, nil))
            if let wifi {
                let dot = wifi.signal >= -60 ? Palette.accent : wifi.signal >= -70 ? Palette.amber : Palette.red
                lines.append(("Signal", "\(wifi.quality) · \(wifi.signal) dBm".replacingOccurrences(of: "-", with: "−"), dot))
            } else {
                lines.append(("Signal", waiting, nil))
            }
            let rate = wifi.map { $0.transmitRate * 1_000_000 } ?? Double(connection.linkBitsPerSecond)
            lines.append(("Link speed", rate > 0 ? Format.linkSpeed(bitsPerSecond: rate) : "–", nil))
        } else {
            let link = Double(connection.linkBitsPerSecond)
            lines.append(("Link speed", link > 0 ? Format.linkSpeed(bitsPerSecond: link) : "–", nil))
        }
        lines.append(("Address", connection.address ?? "–", nil))
        lines.append(("VPN", connection.vpn ? "On" : "Off", nil))
        return lines
    }

    override func drawContent() {
        guard let module else { return }
        let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
        var detail = "Not connected"
        if let connection = module.connection {
            if connection.kind == .wifi {
                detail = ["Wi-Fi", module.details.wifi?.band].compactMap { $0 }.joined(separator: " · ")
            } else {
                let link = Double(connection.linkBitsPerSecond)
                detail = link > 0 ? "Ethernet · \(Format.linkSpeed(bitsPerSecond: link))" : "Ethernet"
            }
        }
        drawTitle("Network", detail: detail)

        // Card 1: download and upload now, and over the last 2 minutes (download up, upload down).
        var y: CGFloat = 36
        card(top: y, height: 150)
        let columns: [(CGFloat, String, String, Double, NSColor)] = [
            (left, "↓", "Download", module.downRate, Palette.accent),
            (centerX + 6, "↑", "Upload", module.upRate, Palette.second),
        ]
        for (index, (x, arrow, word, value, colour)) in columns.enumerated() {
            let arrowWidth = PanelDrawing.text(arrow, x: x, y: y + 10, font: PanelDrawing.captionBold, color: colour)
            PanelDrawing.text(word, x: x + arrowWidth + 3, y: y + 10, font: PanelDrawing.captionBold, color: ink2)
            // In bits (2026-12-08) a speed is longer ("680 Kbit/s"): where it wouldn't fit its half of
            // the card it shrinks a little, on the same baseline.
            let speed = Format.networkRate(value)
            let room = index == 0 ? columns[1].0 - x - 8 : right - x
            let width = NSAttributedString(string: speed, attributes: [.font: Self.bigFont]).size().width
            let font = width <= room ? Self.bigFont
                : NSFont.monospacedDigitSystemFont(ofSize: max(14, floor(20 * room / width * 2) / 2), weight: .bold)
            PanelDrawing.text(speed, x: x, y: y + 26 + Self.bigFont.ascender - font.ascender, font: font, color: ink)
        }
        let range = GraphRange.current, now = GraphClock.now()
        let points = module.graph.shown(range, now: now)
        let chart = NSRect(x: left, y: y + 62, width: contentWidth, height: 56)
        let xs = PanelDrawing.timeMirroredBars(points, range: range, now: now, in: chart, upColor: Palette.accent,
                                               downColor: Palette.second, middle: .separatorColor, floor: 100_000)
        if let busiest = points.map({ $0.values[0] }).max(), busiest >= 1000 {
            PanelDrawing.text("peak ↓ \(Format.networkRate(busiest))", x: left, y: y + 127,
                              font: PanelDrawing.captionFont, color: ink2, maxWidth: contentWidth - 106)
        }
        drawRangeSwitch(right: right, y: y + 125)
        drawHover(over: chart, xs: xs, times: points.map(\.time)) { index in
            let values = points[index].values
            return "↓ \(Format.networkRate(values[0])) · ↑ \(Format.networkRate(values.count > 1 ? values[1] : 0))"
        }

        // Card 2: the connection.
        y += 150 + 8
        let lines = Self.connectionLines(module)
        let cardHeight = Self.connectionCardHeight(lines: lines.count)
        card(top: y, height: cardHeight)
        drawHeading("Connection", y: y + 10, detail: module.connection?.kind.rawValue)
        for (index, line) in lines.enumerated() {
            PanelDrawing.labelValue(line.0, line.1, left: left, right: right, y: y + 30 + CGFloat(index) * 20, dot: line.2)
        }

        // Card 3: the apps using the network most.
        y += cardHeight + 8
        card(top: y, height: 154)
        drawHeading("Busiest apps", y: y + 10, detail: "down + up")
        let apps = module.details.busiestApps
        if apps.isEmpty {
            let note = module.details.lastUpdate == nil ? "Reading…" : "No network activity right now"
            PanelDrawing.text(note, x: left, y: y + 32, font: PanelDrawing.bodyFont, color: ink2)
        }
        for (index, app) in apps.enumerated() {
            PanelDrawing.appRow(app, value: Format.networkRate(app.networkIn + app.networkOut), x: left,
                                y: y + 30 + CGFloat(index) * 24, width: contentWidth)
        }
    }
}
