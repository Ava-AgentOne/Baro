import AppKit

/// One row of the menu: the category's icon, the name, a short detail line, the number, a
/// chevron and a thin bar. Drawn by hand so it follows its menu item's highlight like a native row.
final class MenuRowView: NSView {
    static let size = NSSize(width: 320, height: 42)
    /// The icon's column on the left; the name, detail and bar start after it.
    private static let iconColumn: CGFloat = 22
    private static let iconGap: CGFloat = 8

    let title: String
    private let icon: RowIcon?
    var summary: RowSummary {
        didSet { needsDisplay = true }
    }
    /// `--render` only: draws the row as if the pointer were on it.
    var showsHighlight = false

    init(title: String, icon: RowIcon?, summary: RowSummary) {
        self.title = title
        self.icon = icon
        self.summary = summary
        super.init(frame: NSRect(origin: .zero, size: Self.size))
        autoresizingMask = [.width]
    }

    required init?(coder: NSCoder) {
        fatalError("MenuRowView is built in code")
    }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        PanelDrawing.solidBackground(bounds, topRadius: 0, bottomRadius: 0)
        let highlighted = showsHighlight || (enclosingMenuItem?.isHighlighted ?? false)
        if highlighted {
            NSColor.selectedContentBackgroundColor.setFill()
            NSBezierPath(roundedRect: bounds.insetBy(dx: 5, dy: 0), xRadius: 6, yRadius: 6).fill()
        }
        let ink: NSColor = highlighted ? .white : .labelColor
        let ink2: NSColor = highlighted ? .white : .secondaryLabelColor
        let right = bounds.width - 14

        // The category's icon, centred in its column across both lines of the row: blue like
        // the bars (made blue on request; it was grey), white on the highlight, which is blue itself.
        var left: CGFloat = 14
        if let icon = summary.icon ?? icon {
            if let image = icon.image(colour: highlighted ? .white : summary.iconColor ?? Palette.accent, description: title) {
                let size = image.size
                let rect = NSRect(x: (left + (Self.iconColumn - size.width) / 2).rounded(),
                                  y: (20 - size.height / 2).rounded(), width: size.width, height: size.height)
                image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            }
            left += Self.iconColumn + Self.iconGap
        }

        // Chevron: this row opens a side panel.
        let chevron = NSBezierPath()
        chevron.move(to: NSPoint(x: right - 5, y: 9))
        chevron.line(to: NSPoint(x: right, y: 14))
        chevron.line(to: NSPoint(x: right - 5, y: 19))
        chevron.lineWidth = 1.6
        chevron.lineCapStyle = .round
        chevron.lineJoinStyle = .round
        ink2.setStroke()
        chevron.stroke()

        // The number, right-aligned before the chevron.
        let value = NSAttributedString(string: summary.value, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: ink,
        ])
        let valueX = right - 13 - value.size().width
        value.draw(at: NSPoint(x: valueX, y: 6))

        // The name.
        let name = NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: ink,
        ])
        name.draw(at: NSPoint(x: left, y: 6))

        // The detail line, cut short with "…" if it would run into the number. It starts 42
        // points after the short names (CPU, RAM…); a longer name (Network) pushes it further.
        let detailX = max(left + 42, left + ceil(name.size().width) + 8)
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        NSAttributedString(string: summary.detail, attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: ink2,
            .paragraphStyle: style,
        ]).draw(in: NSRect(x: detailX, y: 8, width: max(0, valueX - 8 - detailX), height: 15))

        // The thin bar: blue, amber from 70%, red from 90%.
        let track = NSRect(x: left, y: 30, width: right - left, height: 4)
        (highlighted ? NSColor.white.withAlphaComponent(0.3) : Palette.track).setFill()
        NSBezierPath(roundedRect: track, xRadius: 2, yRadius: 2).fill()
        let fraction = CGFloat(min(1, max(0, summary.fraction)))
        if fraction > 0 {
            let fill = NSRect(x: track.minX, y: track.minY, width: max(4, track.width * fraction), height: track.height)
            (highlighted ? NSColor.white : summary.barColor ?? Palette.severity(summary.alert)).setFill()
            NSBezierPath(roundedRect: fill, xRadius: 2, yRadius: 2).fill()
        }
    }
}

/// The top of the menu: the Mac's name, then its chip, cores and memory, all read from the Mac.
final class MenuHeaderView: NSView {
    private let title: String
    private let subtitle: String

    init(title: String, subtitle: String) {
        self.title = title
        self.subtitle = subtitle
        super.init(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width, height: 42))
        autoresizingMask = [.width]
    }

    required init?(coder: NSCoder) {
        fatalError("MenuHeaderView is built in code")
    }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        PanelDrawing.solidBackground(bounds, topRadius: 10, bottomRadius: 0)
        NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: NSColor.labelColor,
        ]).draw(at: NSPoint(x: 14, y: 6))
        NSAttributedString(string: subtitle, attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.secondaryLabelColor,
        ]).draw(at: NSPoint(x: 14, y: 23))
    }
}

/// A dividing line on the menu's solid background (macOS's own separators sit on glass).
final class MenuSeparatorView: NSView {
    init() {
        super.init(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width, height: 11))
        autoresizingMask = [.width]
    }

    required init?(coder: NSCoder) {
        fatalError("MenuSeparatorView is built in code")
    }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        PanelDrawing.solidBackground(bounds, topRadius: 0, bottomRadius: 0)
        NSColor.separatorColor.setFill()
        NSRect(x: 14, y: 5, width: bounds.width - 28, height: 1).fill()
    }
}

/// A command line at the bottom of the menu ("Settings…", "Quit Baro") on the menu's
/// solid background. A menu item drawn by its own view gets no click action from the menu,
/// so the view runs its action on mouse-up itself; the keyboard shortcut and Return still go
/// through the menu item.
final class MenuActionView: NSView {
    var title: String { didSet { needsDisplay = true } }
    var shortcut: String { didSet { needsDisplay = true } }
    private let roundBottom: Bool
    private let action: () -> Void

    init(title: String, shortcut: String, roundBottom: Bool, action: @escaping () -> Void) {
        self.title = title
        self.shortcut = shortcut
        self.roundBottom = roundBottom
        self.action = action
        super.init(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width, height: roundBottom ? 27 : 23))
        autoresizingMask = [.width]
    }

    required init?(coder: NSCoder) {
        fatalError("MenuActionView is built in code")
    }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        PanelDrawing.solidBackground(bounds, topRadius: 0, bottomRadius: roundBottom ? 10 : 0)
        let highlighted = enclosingMenuItem?.isHighlighted ?? false
        if highlighted {
            NSColor.selectedContentBackgroundColor.setFill()
            NSBezierPath(roundedRect: NSRect(x: 5, y: 0, width: bounds.width - 10, height: 22), xRadius: 6, yRadius: 6).fill()
        }
        let font = NSFont.systemFont(ofSize: 13)
        NSAttributedString(string: title, attributes: [
            .font: font, .foregroundColor: highlighted ? NSColor.white : NSColor.labelColor,
        ]).draw(at: NSPoint(x: 14, y: 3))
        let key = NSAttributedString(string: shortcut, attributes: [
            .font: font, .foregroundColor: highlighted ? NSColor.white : NSColor.secondaryLabelColor,
        ])
        key.draw(at: NSPoint(x: bounds.width - 14 - key.size().width, y: 3))
    }

    override func mouseUp(with event: NSEvent) {
        enclosingMenuItem?.menu?.cancelTracking()
        action()
    }
}
