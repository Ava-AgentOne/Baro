import AppKit

/// The menu bar icon styles chosen in Phase 1.
enum IconStyle: String {
    case graph   // B: CPU use, one bar per update (16 bars)
    case cores   // D: one bar per core, coloured by how busy that core is

    /// Chosen in Settings; stored as `iconStyle` ("graph" or "cores").
    static var current: IconStyle {
        IconStyle(rawValue: UserDefaults.standard.string(forKey: "iconStyle") ?? "") ?? .graph
    }
}

/// Draws the menu bar icon. Every style also has a "signature": what the picture looks like,
/// as numbers. Two equal signatures draw the same image, so the caller can skip redrawing:
/// macOS repaints the icon on every screen's menu bar, and that is most of Baro's own
/// CPU use.
enum IconRenderer {
    static let graphBars = 16
    private static let height: CGFloat = 16

    // MARK: Style B, moving graph

    static func graphSignature(_ values: [Double], plain: Bool) -> [Int] {
        let recent = Array(values.suffix(graphBars))
        let empty = [Int](repeating: 0, count: graphBars - recent.count)
        return [1, plain ? 1 : 0] + empty + recent.map { barPoints($0) * 4 + (plain ? 0 : severityStep($0)) }
    }

    /// CPU use over the last 16 seconds, newest on the right. Colour: blue, amber from 70%,
    /// red from 90%. Plain: a template image the menu bar tints black or white.
    static func movingGraph(_ values: [Double], plain: Bool) -> NSImage {
        let recent = Array(values.suffix(graphBars))
        let barWidth: CGFloat = 2, gap: CGFloat = 1
        let width = CGFloat(graphBars) * (barWidth + gap) - gap
        return framed(contentWidth: width, plain: plain, description: "CPU graph") { origin in
            let start = graphBars - recent.count
            for (index, value) in recent.enumerated() {
                let x = origin.x + CGFloat(start + index) * (barWidth + gap)
                let bar = NSRect(x: x, y: origin.y, width: barWidth, height: CGFloat(barPoints(value)))
                (plain ? NSColor.black : Palette.severity(value)).setFill()
                NSBezierPath(roundedRect: bar, xRadius: 0.5, yRadius: 0.5).fill()
            }
        }
    }

    // MARK: Style D, core bars

    static func coreSignature(_ groups: [[Double]], plain: Bool) -> [Int] {
        [2, plain ? 1 : 0] + groups.flatMap { $0.map { barPoints($0) * 4 + (plain ? 0 : severityStep($0)) } + [-1] }
    }

    /// One bar per core, fastest group first, a small gap between groups. Each bar has a faint
    /// full-height track so idle cores still show. Colour: each core's own use, like the moving
    /// graph (blue, amber from 70%, red from 90%). Until 2026-12-05 every bar took the CPU
    /// temperature's colour, which kept them all orange on an M5 Pro at 60–68°C; the owner picked
    /// this (option C in Design/core-bars-colours). Plain: template image.
    static func coreBars(_ groups: [[Double]], plain: Bool) -> NSImage {
        let barWidth: CGFloat = 2, gap: CGFloat = 1, groupGap: CGFloat = 3
        let cores = groups.reduce(0) { $0 + $1.count }
        let width = max(1, CGFloat(cores) * (barWidth + gap) - gap + CGFloat(max(0, groups.count - 1)) * (groupGap - gap))
        return framed(contentWidth: width, plain: plain, description: "CPU cores") { origin in
            var x = origin.x
            for (groupIndex, group) in groups.enumerated() {
                if groupIndex > 0 { x += groupGap - gap }
                for value in group {
                    let track = NSRect(x: x, y: origin.y, width: barWidth, height: height)
                    (plain ? NSColor.black.withAlphaComponent(0.25) : Palette.track).setFill()
                    NSBezierPath(roundedRect: track, xRadius: 0.5, yRadius: 0.5).fill()
                    let bar = NSRect(x: x, y: origin.y, width: barWidth, height: CGFloat(barPoints(value)))
                    (plain ? NSColor.black : Palette.severity(value)).setFill()
                    NSBezierPath(roundedRect: bar, xRadius: 0.5, yRadius: 0.5).fill()
                    x += barWidth + gap
                }
            }
        }
    }

    // MARK: The frame

    /// Every part of the icon sits in a thin frame (asked for 2026-12-07), 22 points tall with the
    /// 16-point bars inside. First bright white with round corners; then, on request, iStat Menus'
    /// look: a see-through grey line with small corners (`Palette.iconFrame`). Plain: part of the
    /// template, at half strength.
    private static let frameHeight: CGFloat = 22
    private static let framePadding: CGFloat = 3

    private static func framed(contentWidth: CGFloat, plain: Bool, description: String,
                               draw: @escaping (NSPoint) -> Void) -> NSImage {
        let size = NSSize(width: contentWidth + framePadding * 2, height: frameHeight)
        let image = NSImage(size: size, flipped: false) { _ in
            drawFrame(in: NSRect(origin: .zero, size: size), plain: plain, fill: nil)
            draw(NSPoint(x: framePadding, y: (frameHeight - height) / 2))
            return true
        }
        image.isTemplate = plain
        image.accessibilityDescription = description
        return image
    }

    /// A 1-point frame 19 points tall, centred in a 22-point picture, its lines on whole pixels so
    /// they stay sharp on a plain (1×) display; `fill` goes inside it.
    private static func drawFrame(in rect: NSRect, plain: Bool, fill: NSColor?) {
        let outline = NSRect(x: rect.minX + 0.5, y: rect.minY + 1.5, width: rect.width - 1, height: rect.height - 3)
        let path = NSBezierPath(roundedRect: outline, xRadius: 2, yRadius: 2)
        if let fill {
            fill.setFill()
            path.fill()
        }
        (plain ? NSColor.black.withAlphaComponent(0.5) : Palette.iconFrame).setStroke()
        path.lineWidth = 1
        path.stroke()
    }

    // MARK: Network speeds (beside the bars, switched on in Settings)

    private static let speedFont = NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .semibold)

    static func speedSignature(up: Double, down: Double, plain: Bool) -> [String] {
        [Format.shortRate(up), Format.shortRate(down), plain ? "plain" : "colour"]
    }

    /// Upload over download, as picked on 2026-12-07 (B in Design/network), each number in its
    /// arrow's colour (his change): orange up, blue down. In colour they sit on a dark
    /// see-through pill (his next change, the same day: on a light menu bar they were barely
    /// visible), in the same white frame as the bars. The width fits the widest speed it can
    /// show, so nothing beside it moves. Plain: black or white text and frame (a template), no pill.
    static func networkSpeeds(up: Double, down: Double, plain: Bool) -> NSImage {
        let arrowWidth = ceil(NSAttributedString(string: "↓ ", attributes: [.font: speedFont]).size().width)
        let samples = Settings.networkInBytes ? ["999 KB/s", "999 MB/s", "9.9 MB/s", "9.9 GB/s"]
                                              : ["999 Kbit/s", "999 Mbit/s", "9.9 Mbit/s", "9.9 Gbit/s"]
        let widest = samples.map {
            ceil(NSAttributedString(string: $0, attributes: [.font: speedFont]).size().width)
        }.max() ?? 40
        let inset: CGFloat = 4   // room around the text inside the frame
        let size = NSSize(width: arrowWidth + widest + inset * 2, height: 22)
        let image = NSImage(size: size, flipped: true) { _ in
            drawFrame(in: NSRect(origin: .zero, size: size), plain: plain, fill: plain ? nil : Palette.speedPill)
            let lines: [(String, Double, NSColor)] = [("↑", up, Palette.speedUp), ("↓", down, Palette.speedDown)]
            for (index, line) in lines.enumerated() {
                let colour = plain ? NSColor.black : line.2
                let y = 0.5 + CGFloat(index) * 8.5   // keeps the "/" of the lower line off the frame
                NSAttributedString(string: line.0, attributes: [.font: speedFont, .foregroundColor: colour])
                    .draw(at: NSPoint(x: inset, y: y))
                let number = NSAttributedString(string: Format.shortRate(line.1),
                                                attributes: [.font: speedFont, .foregroundColor: colour])
                number.draw(at: NSPoint(x: size.width - inset - ceil(number.size().width), y: y))
            }
            return true
        }
        image.isTemplate = plain
        image.accessibilityDescription = "Network speeds"
        return image
    }

    /// The CPU bars with the speeds to their right, as one picture: Baro shows them as a
    /// single menu bar item, so they always sit together.
    static func side(by bars: NSImage, _ speeds: NSImage, plain: Bool) -> NSImage {
        let gap: CGFloat = 4
        let height = max(bars.size.height, speeds.size.height)
        let size = NSSize(width: bars.size.width + gap + speeds.size.width, height: height)
        let image = NSImage(size: size, flipped: false) { _ in
            bars.draw(in: NSRect(x: 0, y: ((height - bars.size.height) / 2).rounded(),
                                 width: bars.size.width, height: bars.size.height))
            speeds.draw(in: NSRect(x: bars.size.width + gap, y: ((height - speeds.size.height) / 2).rounded(),
                                   width: speeds.size.width, height: speeds.size.height))
            return true
        }
        image.isTemplate = plain
        image.accessibilityDescription = "CPU and network speeds"
        return image
    }

    // MARK: Shared

    /// Bar height in whole points, at least 1 so an idle second or core still shows.
    private static func barPoints(_ value: Double) -> Int {
        max(1, Int((min(1, max(0, value)) * Double(height)).rounded()))
    }

    /// 0 blue, 1 amber, 2 red: the same steps as `Palette.severity`.
    private static func severityStep(_ value: Double) -> Int {
        value >= 0.9 ? 2 : value >= 0.7 ? 1 : 0
    }
}
