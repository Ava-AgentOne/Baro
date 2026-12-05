import AppKit

/// The line under the menu's header while a new version waits (Phase 5; approved picture:
/// `Design/updates/`): "Baro 0.8.1 is ready · Install…". Its icon sits in the rows' icon column
/// and its text lines up with the rows' names. Clicking it opens the update window; like the
/// rows, it draws its own highlight.
final class UpdateBannerView: NSView {
    var version: String {
        didSet { needsDisplay = true }
    }
    private let action: () -> Void

    init(version: String, action: @escaping () -> Void) {
        self.version = version
        self.action = action
        super.init(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width, height: 38))
        autoresizingMask = [.width]
    }

    required init?(coder: NSCoder) {
        fatalError("UpdateBannerView is built in code")
    }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        PanelDrawing.solidBackground(bounds, topRadius: 0, bottomRadius: 0)
        let highlighted = enclosingMenuItem?.isHighlighted ?? false
        let dark = NSAppearance.currentDrawing().bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let card = NSRect(x: 9, y: 3, width: bounds.width - 18, height: 30)
        let fill = highlighted ? NSColor.selectedContentBackgroundColor
            : dark ? NSColor(hex: 0x338ced, alpha: 0.22) : NSColor(hex: 0x257de0, alpha: 0.12)
        fill.setFill()
        NSBezierPath(roundedRect: card, xRadius: 8, yRadius: 8).fill()

        // A white arrow in a blue circle; on the highlight, a blue arrow in a white one.
        let accent: NSColor = highlighted ? .white : Palette.accent
        let arrow: NSColor = highlighted ? .selectedContentBackgroundColor : .white
        let symbol = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
            .applying(NSImage.SymbolConfiguration(paletteColors: [arrow, accent]))
        if let image = NSImage(systemSymbolName: "arrow.down.circle.fill", accessibilityDescription: nil)?
            .withSymbolConfiguration(symbol) {
            let size = image.size
            image.draw(in: NSRect(x: (14 + (22 - size.width) / 2).rounded(), y: (card.midY - size.height / 2).rounded(),
                                  width: size.width, height: size.height),
                       from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        }
        NSAttributedString(string: "Baro \(version) is ready", attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: highlighted ? NSColor.white : NSColor.labelColor,
        ]).draw(at: NSPoint(x: 44, y: card.minY + 6))
        let install = NSAttributedString(string: "Install…", attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .medium),
            .foregroundColor: accent,
        ])
        install.draw(at: NSPoint(x: card.maxX - 10 - install.size().width, y: card.minY + 6))
    }

    override func mouseUp(with event: NSEvent) {
        enclosingMenuItem?.menu?.cancelTracking()
        action()
    }
}
