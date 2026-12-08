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
        switchTargets = []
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
        let titleWidth = PanelDrawing.text(title, x: margin + 4, y: 9, font: PanelDrawing.titleFont, color: .labelColor)
        // The detail gets the room the title leaves (until 2026-12-07 a fixed width, which a long
        // detail beside "Battery" ran over).
        PanelDrawing.text(detail, x: bounds.width - margin - 4, y: 12, font: PanelDrawing.smallFont,
                          color: .secondaryLabelColor, align: .right,
                          maxWidth: max(0, bounds.width - 2 * margin - 8 - titleWidth - 10))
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

    // MARK: The pointer on a graph, and the range switch (asked for 2026-12-07)

    /// How an index-placed graph spreads its readings: a line's points run edge to edge inside a
    /// small inset (`PanelDrawing.lineChart`, `lines`), bars sit in equal slots (`mirroredBars`).
    enum ChartLayout { case line, bars }

    /// `--render` only: draws a graph as if the pointer rested this far across it (0–1): the
    /// panel's first graph, or the one numbered `renderHoverChart` (0 first).
    var renderHover: CGFloat?
    var renderHoverChart = 0
    private var hoverPoint: NSPoint?
    /// The graphs drawn last time (where each reading sits), so a move of the pointer redraws
    /// only when the reading under it changes.
    private var hoverTargets: [(rect: NSRect, xs: [CGFloat])] = []
    private var shownHover: (chart: Int, index: Int)?
    /// The range switch's choices as drawn last time.
    private var switchTargets: [(rect: NSRect, range: GraphRange)] = []

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas where area.owner === self { removeTrackingArea(area) }
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self))
    }

    override func mouseEntered(with event: NSEvent) { pointer(at: convert(event.locationInWindow, from: nil)) }
    override func mouseMoved(with event: NSEvent) { pointer(at: convert(event.locationInWindow, from: nil)) }
    override func mouseExited(with event: NSEvent) { pointer(at: nil) }
    override func mouseDown(with event: NSEvent) { choose(at: convert(event.locationInWindow, from: nil)) }
    override func mouseUp(with event: NSEvent) {}

    /// Forgets the pointer, as the panel opens or the menu closes.
    func clearHover() {
        hoverPoint = nil
        if shownHover != nil { needsDisplay = true }
    }

    /// While the panel is open it also looks where the pointer is and whether the button is down,
    /// 30 times a second: a menu may not pass mouse events on to a view in an item that can't be
    /// chosen, as the panels are. Each look costs next to nothing; the panel redraws only when
    /// what it shows changes.
    private var pointerTimer: Timer?
    private var buttonWasDown = false

    func panelDidOpen() {
        clearHover()
        buttonWasDown = NSEvent.pressedMouseButtons & 1 != 0
        pointerTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.followPointer() }
        timer.tolerance = 0.01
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
        let buttonDown = NSEvent.pressedMouseButtons & 1 != 0
        if buttonDown, !buttonWasDown, inside { choose(at: point) }
        buttonWasDown = buttonDown
    }

    private func pointer(at point: NSPoint?) {
        hoverPoint = point
        var target: (chart: Int, index: Int)?
        if let point {
            for (chart, graph) in hoverTargets.enumerated() where graph.rect.insetBy(dx: -4, dy: -6).contains(point) {
                if let index = Self.nearest(point.x, in: graph.xs) { target = (chart, index) }
                break
            }
        }
        if target?.chart != shownHover?.chart || target?.index != shownHover?.index { needsDisplay = true }
    }

    /// A press on one of the range switch's choices picks it for every graph.
    private func choose(at point: NSPoint) {
        guard let choice = switchTargets.first(where: { $0.rect.insetBy(dx: 0, dy: -3).contains(point) }),
              choice.range != GraphRange.current else { return }
        GraphRange.current = choice.range
        needsDisplay = true
    }

    /// The range switch (5m · 1h · 12h · 1d), its right edge at `right`, top at `y`: the chosen
    /// range on a blue capsule.
    func drawRangeSwitch(right: CGFloat, y: CGFloat) {
        let font = NSFont.systemFont(ofSize: 10, weight: .semibold)
        let cell: CGFloat = 25, height: CGFloat = 17
        let ranges = GraphRange.allCases
        let left = right - cell * CGFloat(ranges.count)
        NSColor.labelColor.withAlphaComponent(0.07).setFill()
        NSBezierPath(roundedRect: NSRect(x: left, y: y, width: cell * CGFloat(ranges.count), height: height),
                     xRadius: height / 2, yRadius: height / 2).fill()
        let chosen = GraphRange.current
        for (index, range) in ranges.enumerated() {
            let slot = NSRect(x: left + CGFloat(index) * cell, y: y, width: cell, height: height)
            switchTargets.append((slot, range))
            if range == chosen {
                Palette.accent.setFill()
                NSBezierPath(roundedRect: slot.insetBy(dx: 1, dy: 1), xRadius: (height - 2) / 2, yRadius: (height - 2) / 2).fill()
            }
            let text = NSAttributedString(string: range.label, attributes: [
                .font: font, .foregroundColor: range == chosen ? NSColor.white : NSColor.secondaryLabelColor,
            ])
            text.draw(at: NSPoint(x: slot.midX - text.size().width / 2, y: slot.minY + (height - text.size().height) / 2))
        }
    }

    /// For a graph placed by index: where each of its `count` readings sits.
    static func positions(_ layout: ChartLayout, rect: NSRect, slots: Int, count: Int) -> [CGFloat] {
        guard slots > 1 else { return [] }
        return (0..<count).map { index in
            let slot = CGFloat(slots - count + index)
            switch layout {
            case .line:
                let inner = rect.insetBy(dx: 5, dy: 4)
                return inner.minX + slot * inner.width / CGFloat(slots - 1)
            case .bars:
                return rect.minX + (slot + 0.5) * rect.width / CGFloat(slots)
            }
        }
    }

    /// Call right after drawing a graph, with where each reading sits (`xs`) and its time. While
    /// the pointer rests on the graph, a thin line marks the reading under it and a label shows
    /// that reading and its time, above the graph (or below it, `labelBelow`).
    func drawHover(over rect: NSRect, xs: [CGFloat], times: [Date], labelBelow: Bool = false, value: (Int) -> String) {
        let chart = hoverTargets.count
        hoverTargets.append((rect, xs))
        let x: CGFloat
        if let renderHover {
            guard chart == renderHoverChart else { return }
            x = rect.minX + renderHover * rect.width
        } else if let point = hoverPoint, rect.insetBy(dx: -4, dy: -6).contains(point) {
            x = point.x
        } else {
            return
        }
        guard xs.count == times.count, let index = Self.nearest(x, in: xs) else { return }
        shownHover = (chart, index)

        let guideX = xs[index].rounded()
        NSColor.labelColor.withAlphaComponent(0.45).setFill()
        NSRect(x: guideX - 0.5, y: rect.minY, width: 1, height: rect.height).fill()

        let ink = NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(hex: 0x1d1d1f) : .white }
        let reading = NSAttributedString(string: value(index), attributes: [.font: PanelDrawing.captionBold, .foregroundColor: ink])
        let time = NSAttributedString(string: Self.clockText(times[index]),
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

    private static func nearest(_ x: CGFloat, in xs: [CGFloat]) -> Int? {
        xs.indices.min { abs(xs[$0] - x) < abs(xs[$1] - x) }
    }

    /// The time of day with seconds ("9:41:20 AM"), with the day too when it isn't today.
    private static func clockText(_ date: Date) -> String {
        Calendar.current.isDateInToday(date) ? clock.string(from: date) : dayClock.string(from: date)
    }

    private static let clock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("jms")
        return formatter
    }()

    private static let dayClock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("EEEjm")
        return formatter
    }()

    // MARK: Temperature graphs (asked for 2026-12-08; pictures in Design/temperature)

    /// The temperature graphs' fixed scale: 30° at the bottom, 110° at the top.
    static let heatScale = (low: 30.0, high: 110.0)

    /// Temperatures (°C) over the chosen time on the fixed scale, one line per channel, with a
    /// dashed line at 80°, where the temperature dot turns amber. Returns where each reading sits
    /// (for `drawHover`). `missing`: the Mac has no sensor Baro knows, said in the graph's place.
    @discardableResult
    func drawTemperatureGraph(_ points: [GraphSeries.Point], colors: [NSColor], range: GraphRange, now: Date,
                              in chart: NSRect, missing: Bool = false) -> [CGFloat] {
        let scale = Self.heatScale
        let inner = chart.insetBy(dx: 5, dy: 4)
        let warmY = (inner.maxY - CGFloat((Heat.warm - scale.low) / (scale.high - scale.low)) * inner.height).rounded() + 0.5
        let guide = NSBezierPath()
        guide.move(to: NSPoint(x: chart.minX, y: warmY))
        guide.line(to: NSPoint(x: chart.maxX - 22, y: warmY))
        guide.setLineDash([3, 3], count: 2, phase: 0)
        guide.lineWidth = 1
        Palette.amber.withAlphaComponent(0.7).setStroke()
        guide.stroke()
        PanelDrawing.text("\(Int(Heat.warm))°", x: chart.maxX, y: warmY - 6.5, font: NSFont.systemFont(ofSize: 9, weight: .semibold),
                          color: Palette.amber, align: .right)
        if missing {
            PanelDrawing.text("No temperature sensor found", x: chart.midX, y: chart.midY - 7, font: PanelDrawing.captionFont,
                              color: .secondaryLabelColor, align: .center)
        }
        let scaled = points.map { point in
            GraphSeries.Point(time: point.time, values: point.values.map { ($0 - scale.low) / (scale.high - scale.low) })
        }
        return PanelDrawing.timeLines(scaled, channels: colors.enumerated().map { ($0.offset, $0.element) }, range: range,
                                      now: now, in: chart, wash: Palette.wash, baseline: .separatorColor)
    }

    /// "● User 9%   ● System 4%": a dot and grey words for each line of a graph, left to right.
    func drawLegend(_ items: [(text: String, color: NSColor)], y: CGFloat) {
        var x = left
        for item in items {
            PanelDrawing.dot(x: x, centerY: y + 7, color: item.color)
            x += 12 + PanelDrawing.text(item.text, x: x + 12, y: y, font: PanelDrawing.captionFont, color: .secondaryLabelColor) + 14
        }
    }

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
