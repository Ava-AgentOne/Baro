// Pictures of the Network reading proposed for Baro (rule 1: pictures first). Nothing here is in
// the app yet. It is compiled together with Baro's own sources, so the menu's header, rows and
// commands, the panel's cards, chart and app rows, and the CPU icon are the real ones; only the
// Network pieces are drawn here. From the Baro folder:
//
//   swiftc -swift-version 5 -framework IOKit -o <scratch>/draw-network \
//       $(find Sources/Baro -name '*.swift' ! -name main.swift) Design/network/draw_network_screens.swift
//   <scratch>/draw-network Design/network
//
// Writes network-light.png and network-dark.png. Every reading, app and address is made up.

import AppKit

@main
enum DrawNetworkScreens {
    static func main() {
        _ = NSApplication.shared
        let folder = CommandLine.arguments.dropFirst().first ?? "."
        for (mode, name) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            guard let appearance = NSAppearance(named: name) else { continue }
            let (menu, rowTop) = menuView()
            let sheet = Sheet(appearance: appearance,
                              menu: snapshot(menu, appearance: appearance),
                              networkRowTop: rowTop,
                              panel: snapshot(NetworkPanelMock(), appearance: appearance),
                              ethernet: snapshot(EthernetCardMock(), appearance: appearance))
            save(sheet.image(), to: "\(folder)/network-\(mode).png")
        }
        print("Drawn into \(folder)")
    }

    /// Baro's real menu with the proposed fifth row, the pointer on it. Returns the row's top.
    static func menuView() -> (NSView, CGFloat) {
        let rows: [(String, RowIcon, RowSummary)] = [
            ("CPU", .symbol("cpu"), RowSummary(value: "24%", detail: "55° · 3.11 GHz", fraction: 0.24)),
            ("RAM", .symbol("memorychip"), RowSummary(value: "47%", detail: "22.7 of 48 GB · pressure 20%", fraction: 0.47, alert: 0.2)),
            ("SSD", .symbol("internaldrive"), RowSummary(value: "39%", detail: "559 GB free of 995 GB · 35°", fraction: 0.39)),
            ("GPU", .drawn(.graphicsCard), RowSummary(value: "18%", detail: "50° · 1.1 GB in use", fraction: 0.18)),
            ("Network", .symbol("network"), RowSummary(value: Format.rate(Sample.down),
                                                       detail: "↑ \(Format.rate(Sample.up)) · Wi-Fi",
                                                       fraction: Sample.down / Sample.linkBytesPerSecond)),
        ]
        var pieces: [NSView] = [MenuHeaderView(title: "MacBook Pro", subtitle: "Apple M5 Pro · 18 cores · 48 GB"),
                                MenuSeparatorView()]
        for (title, icon, summary) in rows {
            if title == "Network" {
                // Today's rows start every detail line 42 points after the name, which "Network"
                // would run into. Proposed: a longer name pushes its own detail line further right.
                var short = summary
                short.detail = ""
                let row = MenuRowView(title: title, icon: icon, summary: short)
                row.showsHighlight = true
                let overlay = DetailAfterTitle(title: title, detail: summary.detail, value: summary.value, highlighted: true)
                overlay.frame = row.bounds
                row.addSubview(overlay)
                pieces.append(row)
            } else {
                pieces.append(MenuRowView(title: title, icon: icon, summary: summary))
            }
        }
        pieces += [MenuSeparatorView(),
                   MenuActionView(title: "Settings…", shortcut: "⌘,", roundBottom: false) {},
                   MenuActionView(title: "Quit Baro", shortcut: "⌘Q", roundBottom: true) {}]
        let menu = TopDownView(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width,
                                             height: pieces.reduce(0) { $0 + $1.frame.height }))
        var top: CGFloat = 0, rowTop: CGFloat = 0
        for piece in pieces {
            piece.frame.origin = NSPoint(x: 0, y: top)
            menu.addSubview(piece)
            if (piece as? MenuRowView)?.title == "Network" { rowTop = top }
            top += piece.frame.height
        }
        return (menu, rowTop)
    }

    /// A view drawn into a 2× picture, laid out in an off-screen window first.
    static func snapshot(_ view: NSView, appearance: NSAppearance) -> NSImage {
        let size = view.frame.size
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = view
        view.frame = NSRect(origin: .zero, size: size)
        view.layoutSubtreeIfNeeded()
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2),
                                         pixelsHigh: Int(size.height * 2), bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0) else { return NSImage() }
        rep.size = size
        appearance.performAsCurrentDrawingAppearance {
            view.cacheDisplay(in: view.bounds, to: rep)
        }
        let image = NSImage(size: size)
        image.addRepresentation(rep)
        return image
    }

    static func save(_ image: NSImage, to path: String) {
        let size = image.size
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2),
                                         pixelsHigh: Int(size.height * 2), bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}

/// Made-up readings: a Wi-Fi Mac that downloaded a file a minute ago and is now streaming.
enum Sample {
    static let down: Double = 1_200_000          // bytes per second
    static let up: Double = 85_000
    static let linkBytesPerSecond: Double = 1_201_000_000 / 8   // a 1.2 Gbit/s Wi-Fi link

    /// One value per 2 seconds, oldest first: 2 minutes.
    static let downHistory: [Double] = (0..<60).map { index in
        let i = Double(index)
        var value = 140_000 + 60_000 * sin(i * 1.7) + 40_000 * sin(i * 0.6)
        if (18...29).contains(index) { value = 4_300_000 + 500_000 * sin(i * 2.3) }   // a download
        if (44...59).contains(index) { value = 1_150_000 + 180_000 * sin(i * 1.3) }   // streaming
        return max(20_000, value)
    }

    static let upHistory: [Double] = (0..<60).map { index in
        let i = Double(index)
        var value = 45_000 + 25_000 * sin(i * 1.1)
        if (34...38).contains(index) { value = 820_000 + 90_000 * sin(i) }            // a photo sent
        return max(8_000, value)
    }

    /// The menu bar's mini graph: one value per second, the last 16 seconds.
    static let recentDown: [Double] = (0..<16).map { 1_150_000 + 260_000 * sin(Double($0) * 1.4) }
    static let recentUp: [Double] = (0..<16).map { (index: Int) -> Double in
        let wave: Double = 40_000 * sin(Double(index) * 0.9)
        let burst: Double = index == 9 ? 380_000 : 0
        return 70_000 + wave + burst
    }

    static let apps: [(AppUsage, Double)] = [
        (app("Safari", URL(fileURLWithPath: "/Applications/Safari.app").resolvingSymlinksInPath().path), 820_000),
        (app("Music", "/System/Applications/Music.app"), 310_000),
        (app("Photos", "/System/Applications/Photos.app"), 96_000),
        (app("Mail", "/System/Applications/Mail.app"), 14_000),
        (app("Messages", "/System/Applications/Messages.app"), 6_000),
    ]

    private static func app(_ name: String, _ path: String) -> AppUsage {
        AppUsage(name: name, bundlePath: path, memory: 0, cpu: 0, diskRead: 0, diskWrite: 0)
    }

    /// Per-core use for the CPU icon beside the proposed menu bar items: Super, then Performance.
    static let cores: [[Double]] = [
        [0.32, 0.12, 0.08, 0.55, 0.05, 0.18],
        [0.22, 0.10, 0.05, 0.04, 0.12, 0.30, 0.06, 0.02, 0.08, 0.15, 0.03, 0.05],
    ]
}

/// The proposed Network panel, in the other panels' card style and 240-point width.
final class NetworkPanelMock: CardPanelView {
    static let bigFont = NSFont.monospacedDigitSystemFont(ofSize: 20, weight: .bold)

    init() {
        super.init(height: 522)
    }

    required init?(coder: NSCoder) {
        fatalError("Built in code")
    }

    override func drawContent() {
        let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
        drawTitle("Network", detail: "Wi-Fi · 5 GHz")

        // Card 1: download and upload now, and over the last 2 minutes.
        var y: CGFloat = 36
        card(top: y, height: 150)
        let columns: [(CGFloat, String, String, Double, NSColor)] = [
            (left, "↓", "Download", Sample.down, Palette.accent), (centerX + 6, "↑", "Upload", Sample.up, Palette.second),
        ]
        for (x, arrow, word, value, colour) in columns {
            let arrowWidth = PanelDrawing.text(arrow, x: x, y: y + 10, font: PanelDrawing.captionBold, color: colour)
            PanelDrawing.text(word, x: x + arrowWidth + 3, y: y + 10, font: PanelDrawing.captionBold, color: ink2)
            PanelDrawing.text(Format.rate(value), x: x, y: y + 26, font: Self.bigFont, color: ink)
        }
        PanelDrawing.mirroredBars(up: Sample.downHistory, down: Sample.upHistory, slots: 60,
                                  in: NSRect(x: left, y: y + 62, width: contentWidth, height: 56),
                                  upColor: Palette.accent, downColor: Palette.second,
                                  middle: .separatorColor, floor: 100_000)
        PanelDrawing.text("Last 2 minutes", x: left, y: y + 126, font: PanelDrawing.captionFont, color: ink2)
        PanelDrawing.text("busiest ↓ \(Format.rate(Sample.downHistory.max() ?? 0))", x: right, y: y + 126,
                          font: PanelDrawing.captionFont, color: ink2, align: .right)

        // Card 2: the connection.
        y += 150 + 8
        card(top: y, height: 156)
        drawHeading("Connection", y: y + 10, detail: "Wi-Fi")
        let rows: [(String, String, NSColor?)] = [
            ("Standard", "Wi-Fi 6 (802.11ax)", nil),
            ("Band", "5 GHz · channel 36", nil),
            ("Signal", "Good · −52 dBm", Palette.accent),
            ("Link speed", "1.2 Gbit/s", nil),
            ("Address", "192.168.1.20", nil),
            ("VPN", "On", nil),
        ]
        for (index, row) in rows.enumerated() {
            PanelDrawing.labelValue(row.0, row.1, left: left, right: right, y: y + 30 + CGFloat(index) * 20, dot: row.2)
        }

        // Card 3: the apps using the network most.
        y += 156 + 8
        card(top: y, height: 154)
        drawHeading("Busiest apps", y: y + 10, detail: "down + up")
        for (index, (app, rate)) in Sample.apps.enumerated() {
            PanelDrawing.appRow(app, value: Format.rate(rate), x: left, y: y + 30 + CGFloat(index) * 24, width: contentWidth)
        }
    }
}

/// The Connection card on a cable, as on a Mac Studio.
final class EthernetCardMock: CardPanelView {
    init() {
        super.init(height: 112)
    }

    required init?(coder: NSCoder) {
        fatalError("Built in code")
    }

    override func drawContent() {
        card(top: 10, height: 92)
        drawHeading("Connection", y: 20, detail: "Ethernet")
        let rows = [("Link speed", "10 Gbit/s"), ("Address", "192.168.1.30"), ("VPN", "Off")]
        for (index, row) in rows.enumerated() {
            PanelDrawing.labelValue(row.0, row.1, left: left, right: right, y: 40 + CGFloat(index) * 20)
        }
    }
}

/// The proposed menu bar items, drawn the way Baro draws its icon: 16 points tall.
enum NetworkItem {
    static let font = NSFont.monospacedDigitSystemFont(ofSize: 9.5, weight: .semibold)

    /// B: two lines, upload over download, each number in its arrow's colour (his change when he
    /// picked B). The width is fixed (the widest speed it can show), so nothing beside it moves.
    static func speeds(up: Double, down: Double) -> NSImage {
        let arrowWidth = NSAttributedString(string: "↓ ", attributes: [.font: font]).size().width
        let widest = NSAttributedString(string: "999 KB/s", attributes: [.font: font]).size().width
        let size = NSSize(width: ceil(arrowWidth + widest), height: 22)
        return NSImage(size: size, flipped: true) { _ in
            for (line, (arrow, value, colour)) in [("↑", up, Palette.second), ("↓", down, Palette.accent)].enumerated() {
                let y = CGFloat(line) * 10.5
                NSAttributedString(string: arrow, attributes: [.font: font, .foregroundColor: colour])
                    .draw(at: NSPoint(x: 0, y: y))
                let number = NSAttributedString(string: Format.rate(value), attributes: [.font: font, .foregroundColor: colour])
                number.draw(at: NSPoint(x: size.width - number.size().width, y: y))
            }
            return true
        }
    }

    /// C: the last 16 seconds, download up from the middle line, upload down.
    static func graph(down: [Double], up: [Double]) -> NSImage {
        let barWidth: CGFloat = 2, gap: CGFloat = 1, height: CGFloat = 16
        let size = NSSize(width: CGFloat(down.count) * (barWidth + gap) - gap, height: height)
        let scale = max(100_000, zip(down, up).map { max($0, $1) }.max() ?? 0)
        return NSImage(size: size, flipped: false) { _ in
            Palette.track.setFill()
            NSRect(x: 0, y: height / 2 - 0.5, width: size.width, height: 1).fill()
            for index in down.indices {
                let x = CGFloat(index) * (barWidth + gap)
                let upward = max(1, CGFloat(down[index] / scale) * (height / 2 - 0.5))
                let downward = max(1, CGFloat(up[index] / scale) * (height / 2 - 0.5))
                Palette.accent.setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: height / 2 + 0.5, width: barWidth, height: upward),
                             xRadius: 0.5, yRadius: 0.5).fill()
                Palette.second.setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: height / 2 - 0.5 - downward, width: barWidth, height: downward),
                             xRadius: 0.5, yRadius: 0.5).fill()
            }
            return true
        }
    }
}

struct Sheet {
    let appearance: NSAppearance
    let menu: NSImage
    let networkRowTop: CGFloat
    let panel: NSImage
    let ethernet: NSImage

    private static let margin: CGFloat = 40
    private static let gap: CGFloat = 64
    private static let headingHeight: CGFloat = 100
    private static let stripWidth: CGFloat = 440
    private static let stripHeight: CGFloat = 30

    func image() -> NSImage {
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let column1 = Self.margin
        let panelX = column1 + menu.size.width + 3
        let column2 = panelX + panel.size.width + Self.gap
        let top = Self.margin + Self.headingHeight
        let panelTop = top + networkRowTop
        let size = NSSize(width: column2 + Self.stripWidth + Self.margin,
                          height: max(panelTop + panel.size.height, top + 620) + Self.margin)
        return NSImage(size: size, flipped: true) { rect in
            appearance.performAsCurrentDrawingAppearance {
                NSColor(hex: dark ? 0x141416 : 0xdfe2e7).setFill()
                rect.fill()

                heading("1 · In the menu, and its panel",
                        note: "A fifth row: the download speed, with upload and the connection under it. Its bar shows how much of the connection's speed is in use, so it stays short unless something downloads flat out. The panel opens on hover, like the others. It leaves out the Wi-Fi's name: macOS shows that only to apps allowed to see your location.",
                        x: column1, width: panelX + panel.size.width - column1)
                frame(menu, at: NSPoint(x: column1, y: top), radius: 10, dark: dark)
                frame(panel, at: NSPoint(x: panelX, y: panelTop), radius: 10, dark: dark)
                pointer(at: NSPoint(x: column1 + 190, y: top + networkRowTop + 24))

                heading("2 · In the menu bar: B picked",
                        note: "B and C add one choice to Settings (Network in the menu bar: Off, Speeds or Graph). Both follow Colour or Plain and the Refresh speed. With A, the network is read only while the menu is open.",
                        x: column2, width: Self.stripWidth)
                let ink = NSColor(hex: dark ? 0xf5f5f7 : 0x1d1d1f)
                let options: [(String, String, NSImage?)] = [
                    ("A · Nothing new", "Only Baro's CPU bars, as today.", nil),
                    ("B · Speeds (picked)", "Upload over download beside the CPU bars, numbers in the arrows' colours.",
                     NetworkItem.speeds(up: Sample.up, down: Sample.down)),
                    ("C · Small graph", "The last 16 seconds: download up, upload down.",
                     NetworkItem.graph(down: Sample.recentDown, up: Sample.recentUp)),
                ]
                var y = top
                for (title, note, item) in options {
                    caption(title, note: note, x: column2, y: y)
                    strip(at: NSPoint(x: column2, y: y + 40), item: item, ink: ink, dark: dark)
                    y += 40 + Self.stripHeight + 26
                }

                y += 14
                heading("3 · On a cable", note: "On Ethernet, as on a Mac Studio, the Connection card shows the cable's speed in place of the Wi-Fi lines.",
                        x: column2, width: Self.stripWidth, top: y)
                frame(ethernet, at: NSPoint(x: column2, y: y + 62), radius: 10, dark: dark)
            }
            return true
        }
    }

    private func heading(_ title: String, note: String, x: CGFloat, width: CGFloat, top: CGFloat = Self.margin) {
        NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 17, weight: .bold), .foregroundColor: NSColor.labelColor,
        ]).draw(at: NSPoint(x: x, y: top))
        NSAttributedString(string: note, attributes: [
            .font: NSFont.systemFont(ofSize: 12.5), .foregroundColor: NSColor.secondaryLabelColor,
        ]).draw(with: NSRect(x: x, y: top + 28, width: width, height: Self.headingHeight - 30),
                options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
    }

    private func caption(_ title: String, note: String, x: CGFloat, y: CGFloat) {
        NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: NSColor.labelColor,
        ]).draw(at: NSPoint(x: x, y: y))
        NSAttributedString(string: note, attributes: [
            .font: NSFont.systemFont(ofSize: 12), .foregroundColor: NSColor.secondaryLabelColor,
        ]).draw(at: NSPoint(x: x, y: y + 18))
    }

    /// The right-hand end of a menu bar: Baro's CPU bars, the proposed item, macOS's own icons
    /// and the clock.
    private func strip(at origin: NSPoint, item: NSImage?, ink: NSColor, dark: Bool) {
        let rect = NSRect(x: origin.x, y: origin.y, width: Self.stripWidth, height: Self.stripHeight)
        let shape = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)
        NSColor(hex: dark ? 0x26262a : 0xf7f7f9).setFill()
        shape.fill()
        (dark ? NSColor.white.withAlphaComponent(0.12) : NSColor.black.withAlphaComponent(0.1)).setStroke()
        shape.lineWidth = 0.5
        shape.stroke()

        let clock = NSAttributedString(string: "Mon 7 Dec  9:41", attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: ink,
        ])
        var x = rect.maxX - 14 - clock.size().width
        clock.draw(at: NSPoint(x: x, y: rect.minY + (Self.stripHeight - clock.size().height) / 2))
        let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
            .applying(NSImage.SymbolConfiguration(paletteColors: [ink]))
        for symbol in ["switch.2", "magnifyingglass", "wifi", "battery.75percent"] {
            guard let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
                .withSymbolConfiguration(configuration) else { continue }
            x -= 17 + image.size.width
            draw(image, at: NSPoint(x: x, y: rect.minY + ((Self.stripHeight - image.size.height) / 2).rounded()))
        }
        if let item {
            x -= 16 + item.size.width
            draw(item, at: NSPoint(x: x, y: rect.minY + ((Self.stripHeight - item.size.height) / 2).rounded()))
            x += 6   // Baro's two items sit closer together than macOS's own
        }
        let cores = IconRenderer.coreBars(Sample.cores, plain: false)
        x -= 16 + cores.size.width
        draw(cores, at: NSPoint(x: x, y: rect.minY + ((Self.stripHeight - cores.size.height) / 2).rounded()))
    }

    private func draw(_ image: NSImage, at origin: NSPoint) {
        image.draw(in: NSRect(origin: origin, size: image.size), from: .zero, operation: .sourceOver,
                   fraction: 1, respectFlipped: true, hints: nil)
    }

    /// A menu or panel with a soft shadow and rounded corners.
    private func frame(_ image: NSImage, at origin: NSPoint, radius: CGFloat, dark: Bool) {
        let rect = NSRect(origin: origin, size: image.size)
        let shape = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(dark ? 0.55 : 0.22)
        shadow.shadowBlurRadius = 22
        shadow.shadowOffset = NSSize(width: 0, height: -6)
        shadow.set()
        NSColor(hex: dark ? 0x1c1c1e : 0xebebee).setFill()
        shape.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        draw(image, at: origin)
        NSGraphicsContext.restoreGraphicsState()
        (dark ? NSColor.white.withAlphaComponent(0.14) : NSColor.black.withAlphaComponent(0.12)).setStroke()
        let border = NSBezierPath(roundedRect: rect.insetBy(dx: 0.25, dy: 0.25), xRadius: radius, yRadius: radius)
        border.lineWidth = 0.5
        border.stroke()
    }

    /// The arrow pointer, drawn (the system's cursor picture doesn't draw into a picture).
    private func pointer(at tip: NSPoint) {
        let corners: [(CGFloat, CGFloat)] = [(0, 0), (0, 17), (4.1, 13.2), (7, 19.8), (9.7, 18.6), (6.9, 12.3), (12.2, 12.3)]
        let arrow = NSBezierPath()
        arrow.move(to: tip)
        for (x, y) in corners.dropFirst() { arrow.line(to: NSPoint(x: tip.x + x, y: tip.y + y)) }
        arrow.close()
        arrow.lineJoinStyle = .round
        arrow.lineWidth = 2.6
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.4)
        shadow.shadowBlurRadius = 6
        shadow.shadowOffset = NSSize(width: 0, height: -3)
        shadow.set()
        NSColor.white.setStroke()
        arrow.stroke()
        NSGraphicsContext.restoreGraphicsState()
        NSColor.black.setFill()
        arrow.fill()
    }
}

/// The Network row's detail line, drawn after its name (see `menuView`), with the same font,
/// colour and "…" as `MenuRowView`'s.
final class DetailAfterTitle: NSView {
    let title: String, detail: String, value: String, highlighted: Bool

    init(title: String, detail: String, value: String, highlighted: Bool) {
        self.title = title
        self.detail = detail
        self.value = value
        self.highlighted = highlighted
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("Built in code")
    }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let left: CGFloat = 14 + 22 + 8
        let titleWidth = NSAttributedString(string: title, attributes: [.font: NSFont.systemFont(ofSize: 13, weight: .semibold)]).size().width
        let valueWidth = NSAttributedString(string: value, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold),
        ]).size().width
        let valueX = bounds.width - 14 - 13 - valueWidth
        let detailX = max(left + 42, left + ceil(titleWidth) + 8)
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        NSAttributedString(string: detail, attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: highlighted ? NSColor.white : NSColor.secondaryLabelColor,
            .paragraphStyle: style,
        ]).draw(in: NSRect(x: detailX, y: 8, width: max(0, valueX - 8 - detailX), height: 15))
    }
}

/// A plain container whose y axis runs downward, for stacking the menu's pieces.
final class TopDownView: NSView {
    override var isFlipped: Bool { true }
}
