import AppKit

extension RowIcon {
    /// The picture at the menu row's size (SF Symbols at 15 pt, regular weight) in one colour.
    func image(colour: NSColor, description: String) -> NSImage? {
        switch self {
        case .symbol(let name):
            let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
                .applying(NSImage.SymbolConfiguration(paletteColors: [colour]))
            return NSImage(systemSymbolName: name, accessibilityDescription: description)?.withSymbolConfiguration(config)
        case .drawn(let icon):
            return icon.image(colour: colour)
        }
    }
}

/// Icons Baro draws itself, for things Apple has no symbol for. Each is drawn to sit beside the
/// SF Symbols of the other rows: no taller than they are, with lines about 1.3 pt wide.
enum DrawnIcon {
    /// A graphics card seen from the side: the metal bracket on the left, the card with two fans,
    /// the connector along the bottom. Picked by the owner on 2026-12-05 from twelve options
    /// (B in Design/gpu-icon/options-*.png; draw_gpu_options.swift there draws the same).
    case graphicsCard

    func image(colour: NSColor) -> NSImage {
        switch self {
        case .graphicsCard:
            // Drawn when the row is drawn, so a light/dark colour picks the row's own step.
            return NSImage(size: NSSize(width: 21, height: 15), flipped: true) { _ in
                colour.setStroke()
                colour.setFill()
                Self.line(from: NSPoint(x: 1, y: 0.8), to: NSPoint(x: 1, y: 14))           // bracket
                let body = NSBezierPath(roundedRect: NSRect(x: 3.2, y: 1.5, width: 16.8, height: 9.5), xRadius: 2, yRadius: 2)
                body.lineWidth = 1.3
                body.stroke()
                for x: CGFloat in [8.4, 14.8] {                                               // two fans with hubs
                    let fan = NSBezierPath(ovalIn: NSRect(x: x - 2.55, y: 3.7, width: 5.1, height: 5.1))
                    fan.lineWidth = 1.15
                    fan.stroke()
                    NSBezierPath(ovalIn: NSRect(x: x - 0.85, y: 5.4, width: 1.7, height: 1.7)).fill()
                }
                Self.line(from: NSPoint(x: 6, y: 13.2), to: NSPoint(x: 11.6, y: 13.2))      // connector,
                Self.line(from: NSPoint(x: 13.2, y: 13.2), to: NSPoint(x: 17.4, y: 13.2))   // with its notch
                return true
            }
        }
    }

    private static func line(from start: NSPoint, to end: NSPoint) {
        let path = NSBezierPath()
        path.move(to: start)
        path.line(to: end)
        path.lineWidth = 1.3
        path.lineCapStyle = .round
        path.stroke()
    }
}
