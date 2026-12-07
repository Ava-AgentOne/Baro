import AppKit

/// The shared frame of every side panel: 240 points wide, a title line, then sections on
/// raised cards (`PanelDrawing.card`). Subclasses draw their own sections.
class CardPanelView: NSView {
    static let panelWidth: CGFloat = 240
    let margin: CGFloat = 10   // cards sit this far in from the panel's edges
    let pad: CGFloat = 10      // content sits this far inside a card
    var left: CGFloat { margin + pad }
    var right: CGFloat { bounds.width - margin - pad }
    var contentWidth: CGFloat { right - left }
    var centerX: CGFloat { bounds.width / 2 }

    init(height: CGFloat) {
        super.init(frame: NSRect(x: 0, y: 0, width: Self.panelWidth, height: height))
    }

    required init?(coder: NSCoder) {
        fatalError("Panels are built in code")
    }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        PanelDrawing.panelBackground(bounds)
        hoverTargets = []
        shownHover = nil
        drawContent()
    }

    /// Each panel draws its title and cards here, on top of the solid background.
    func drawContent() {}

    /// Called as the menu opens, before any panel shows: a panel whose content changes length
    /// (the Network panel: more lines on Wi-Fi than on a cable) takes its new height here.
    func fitToContent() {}

    /// "CPU" on the left, a short description on the right.
    func drawTitle(_ title: String, detail: String) {
        PanelDrawing.text(title, x: margin + 4, y: 9, font: PanelDrawing.titleFont, color: .labelColor)
        PanelDrawing.text(detail, x: bounds.width - margin - 4, y: 12, font: PanelDrawing.smallFont,
                          color: .secondaryLabelColor, align: .right, maxWidth: bounds.width - 2 * margin - 50)
    }

    func card(top: CGFloat, height: CGFloat) {
        PanelDrawing.card(NSRect(x: margin, y: top, width: bounds.width - 2 * margin, height: height))
    }

    /// A centred half-circle dial with its value inside and two lines of text below.
    /// Takes 113 points from `top`.
    func drawDial(top: CGFloat, value: String, label: String, sub: String,
                  parts: [(fraction: Double, color: NSColor)]) {
        PanelDrawing.dial(center: NSPoint(x: centerX, y: top + 70), track: Palette.empty, parts: parts)
        PanelDrawing.text(value, x: centerX, y: top + 44, font: PanelDrawing.dialFont, color: .labelColor, align: .center)
        PanelDrawing.text(label, x: centerX, y: top + 80, font: PanelDrawing.labelFont, color: .labelColor, align: .center)
        PanelDrawing.text(sub, x: centerX, y: top + 97, font: PanelDrawing.captionFont, color: .secondaryLabelColor,
                          align: .center, maxWidth: contentWidth)
    }

    /// A card heading in small grey bold, with optional grey text on the right.
    func drawHeading(_ heading: String, y: CGFloat, detail: String? = nil) {
        PanelDrawing.text(heading, x: left, y: y, font: PanelDrawing.captionBold, color: .secondaryLabelColor)
        if let detail {
            PanelDrawing.text(detail, x: right, y: y, font: PanelDrawing.captionFont, color: .secondaryLabelColor, align: .right)
        }
    }

    // MARK: The pointer on a graph (asked for 2026-12-07)

    /// How a graph places its readings: a line's points run edge to edge inside a small inset
    /// (`PanelDrawing.lineChart`, `lines`), bars sit in equal slots (`mirroredBars`).
    enum ChartLayout { case line, bars }

    /// `--render` only: draws every graph as if the pointer rested this far across it (0–1).
    var renderHover: CGFloat?
    private var hoverPoint: NSPoint?
    /// The graphs drawn last time, so a move of the pointer redraws only when the reading under
    /// it changes.
    private var hoverTargets: [(rect: NSRect, layout: ChartLayout, slots: Int, count: Int)] = []
    private var shownHover: (chart: Int, index: Int)?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas where area.owner === self { removeTrackingArea(area) }
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self))
    }

    override func mouseEntered(with event: NSEvent) { pointer(at: convert(event.locationInWindow, from: nil)) }
    override func mouseMoved(with event: NSEvent) { pointer(at: convert(event.locationInWindow, from: nil)) }
    override func mouseExited(with event: NSEvent) { pointer(at: nil) }

    /// Forgets the pointer, as the panel opens or the menu closes.
    func clearHover() {
        hoverPoint = nil
        if shownHover != nil { needsDisplay = true }
    }

    /// While the panel is open it also looks where the pointer is, ten times a second: a menu
    /// may not pass mouse moves on to a view in an item that can't be chosen, as the panels are.
    /// Checking costs next to nothing; the panel redraws only when the reading under the pointer
    /// changes.
    private var pointerTimer: Timer?

    func panelDidOpen() {
        clearHover()
        pointerTimer?.invalidate()
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in self?.followPointer() }
        timer.tolerance = 0.03
        RunLoop.main.add(timer, forMode: .common)   // menus track in their own run loop mode
        pointerTimer = timer
    }

    func panelDidClose() {
        pointerTimer?.invalidate()
        pointerTimer = nil
        clearHover()
    }

    private func followPointer() {
        guard let window, window.isVisible else { return }
        let point = convert(window.convertPoint(fromScreen: NSEvent.mouseLocation), from: nil)
        let inside = bounds.contains(point)
        if inside || hoverPoint != nil { pointer(at: inside ? point : nil) }
    }

    private func pointer(at point: NSPoint?) {
        hoverPoint = point
        var target: (chart: Int, index: Int)?
        if let point {
            for (chart, graph) in hoverTargets.enumerated() where graph.rect.insetBy(dx: -4, dy: -6).contains(point) {
                if let index = Self.reading(at: point.x, graph.rect, graph.layout, graph.slots, graph.count) {
                    target = (chart, index)
                }
                break
            }
        }
        if target?.chart != shownHover?.chart || target?.index != shownHover?.index { needsDisplay = true }
    }

    /// Call right after drawing a graph. While the pointer rests on it, a thin line marks the
    /// reading under the pointer and a label shows that reading and its time, above the graph
    /// (or below it, `labelBelow`).
    func drawHover(over rect: NSRect, layout: ChartLayout, slots: Int, times: [Date], labelBelow: Bool = false,
                   value: (Int) -> String) {
        let chart = hoverTargets.count
        hoverTargets.append((rect, layout, slots, times.count))
        let x: CGFloat
        if let renderHover {
            x = rect.minX + renderHover * rect.width
        } else if let point = hoverPoint, rect.insetBy(dx: -4, dy: -6).contains(point) {
            x = point.x
        } else {
            return
        }
        guard let index = Self.reading(at: x, rect, layout, slots, times.count) else { return }
        shownHover = (chart, index)

        let guideX = (Self.position(of: index, rect, layout, slots, times.count)).rounded()
        NSColor.labelColor.withAlphaComponent(0.45).setFill()
        NSRect(x: guideX - 0.5, y: rect.minY, width: 1, height: rect.height).fill()

        let ink = NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(hex: 0x1d1d1f) : .white }
        let reading = NSAttributedString(string: value(index), attributes: [.font: PanelDrawing.captionBold, .foregroundColor: ink])
        let time = NSAttributedString(string: Self.clock.string(from: times[index]),
                                      attributes: [.font: PanelDrawing.captionFont, .foregroundColor: ink.withAlphaComponent(0.75)])
        let width = ceil(max(reading.size().width, time.size().width)) + 14, height: CGFloat = 32
        let bubbleX = min(max(guideX - width / 2, margin + 2), bounds.width - margin - 2 - width)
        let bubble = NSRect(x: bubbleX, y: labelBelow ? rect.maxY + 3 : rect.minY - height - 3, width: width, height: height)
        // Solid, so the heading under it doesn't show through.
        NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(hex: 0xf2f2f4) : NSColor(hex: 0x2a2a2d) }.setFill()
        NSBezierPath(roundedRect: bubble, xRadius: 6, yRadius: 6).fill()
        reading.draw(at: NSPoint(x: bubble.midX - reading.size().width / 2, y: bubble.minY + 3))
        time.draw(at: NSPoint(x: bubble.midX - time.size().width / 2, y: bubble.minY + 17))
    }

    /// The reading nearest to `x` (the oldest or newest when beyond them); nil when there is none.
    private static func reading(at x: CGFloat, _ rect: NSRect, _ layout: ChartLayout, _ slots: Int, _ count: Int) -> Int? {
        guard count > 0, slots > 1 else { return nil }
        let slot: Int
        switch layout {
        case .line:
            let inner = rect.insetBy(dx: 5, dy: 4)
            slot = Int(((x - inner.minX) / (inner.width / CGFloat(slots - 1))).rounded())
        case .bars:
            slot = Int(floor((x - rect.minX) / (rect.width / CGFloat(slots))))
        }
        return min(max(slot - (slots - count), 0), count - 1)
    }

    private static func position(of index: Int, _ rect: NSRect, _ layout: ChartLayout, _ slots: Int, _ count: Int) -> CGFloat {
        let slot = CGFloat(slots - count + index)
        switch layout {
        case .line:
            let inner = rect.insetBy(dx: 5, dy: 4)
            return inner.minX + slot * inner.width / CGFloat(slots - 1)
        case .bars:
            return rect.minX + (slot + 0.5) * rect.width / CGFloat(slots)
        }
    }

    /// The time of day with seconds, as this Mac writes it ("9:41:20 AM", "09:41:20").
    private static let clock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("jms")
        return formatter
    }()

    /// "Temperature ...... ● 46° · hottest 52°", the dot coloured by heat.
    func drawTemperature(_ reading: TemperatureReading?, y: CGFloat) {
        guard let reading else {
            PanelDrawing.labelValue("Temperature", "–", left: left, right: right, y: y)
            return
        }
        let value = "\(Format.celsius(reading.average)) · hottest \(Format.celsius(reading.hottest))"
        PanelDrawing.labelValue("Temperature", value, left: left, right: right, y: y,
                                dot: Palette.heat(Heat.step(reading.average)))
    }
}
