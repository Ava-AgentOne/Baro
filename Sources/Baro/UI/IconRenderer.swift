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
        let size = NSSize(width: CGFloat(graphBars) * (barWidth + gap) - gap, height: height)
        let image = NSImage(size: size, flipped: false) { _ in
            let start = graphBars - recent.count
            for (index, value) in recent.enumerated() {
                let x = CGFloat(start + index) * (barWidth + gap)
                let bar = NSRect(x: x, y: 0, width: barWidth, height: CGFloat(barPoints(value)))
                (plain ? NSColor.black : Palette.severity(value)).setFill()
                NSBezierPath(roundedRect: bar, xRadius: 0.5, yRadius: 0.5).fill()
            }
            return true
        }
        image.isTemplate = plain
        image.accessibilityDescription = "CPU graph"
        return image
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
        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
            var x: CGFloat = 0
            for (groupIndex, group) in groups.enumerated() {
                if groupIndex > 0 { x += groupGap - gap }
                for value in group {
                    let track = NSRect(x: x, y: 0, width: barWidth, height: height)
                    (plain ? NSColor.black.withAlphaComponent(0.25) : Palette.track).setFill()
                    NSBezierPath(roundedRect: track, xRadius: 0.5, yRadius: 0.5).fill()
                    let bar = NSRect(x: x, y: 0, width: barWidth, height: CGFloat(barPoints(value)))
                    (plain ? NSColor.black : Palette.severity(value)).setFill()
                    NSBezierPath(roundedRect: bar, xRadius: 0.5, yRadius: 0.5).fill()
                    x += barWidth + gap
                }
            }
            return true
        }
        image.isTemplate = plain
        image.accessibilityDescription = "CPU cores"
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
