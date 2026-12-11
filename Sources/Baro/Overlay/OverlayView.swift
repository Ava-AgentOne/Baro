import AppKit

/// Draws the overlay in its chosen layout (pictures: Design/overlay): A a strip, B a list,
/// C small graphs. White figures with a shadow, so they read over a bright game even with no box.
final class OverlayView: NSView {
    var lines: [OverlayLine] = []
    /// Each line's last minute (or so), oldest first, by its label.
    var graphs: [String: [Double]] = [:]
    var layout: OverlayLayout = .list
    var scale: CGFloat = 1
    var background: Double = 0.45
    var colours: OverlayColours = .baro
    /// While Settings is open: a dashed outline, to show it can be dragged.
    var showsFrame = false

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    private var labelFont: NSFont { .systemFont(ofSize: 10.5 * scale, weight: .heavy) }
    private var valueFont: NSFont { .monospacedDigitSystemFont(ofSize: 13 * scale, weight: .semibold) }
    private var labelKern: CGFloat { 0.6 * scale }

    // MARK: Sizes

    private func width(_ text: String, _ font: NSFont, kern: CGFloat = 0) -> CGFloat {
        ceil(NSAttributedString(string: text, attributes: [.font: font, .kern: kern]).size().width)
    }

    private func figuresWidth(_ figures: [OverlayFigure]) -> CGFloat {
        guard !figures.isEmpty else { return 0 }
        return figures.map { width($0.text, valueFont) }.reduce(0, +) + 6 * scale * CGFloat(figures.count - 1)
    }

    private func labelWidth(_ line: OverlayLine) -> CGFloat { width(line.label, labelFont, kern: labelKern) }

    private var stripGap: CGFloat { 13 * scale }

    private func tileSize() -> NSSize {
        let widest = lines.map { labelWidth($0) + 10 * scale + figuresWidth($0.short) }.max() ?? 0
        return NSSize(width: ceil(max(118 * scale, widest + 14 * scale)), height: ceil(56 * scale))
    }

    /// The size the current lines need.
    func fittingSize() -> NSSize {
        guard !lines.isEmpty else { return NSSize(width: 1, height: 1) }
        switch layout {
        case .strip:
            let items = lines.map { labelWidth($0) + 6 * scale + figuresWidth($0.short) }
            return NSSize(width: ceil(items.reduce(0, +) + stripGap * CGFloat(items.count - 1) + 24 * scale), height: ceil(26 * scale))
        case .list:
            let labels = (lines.map(labelWidth).max() ?? 0) + 12 * scale
            let figures = lines.map { figuresWidth($0.parts) }.max() ?? 0
            return NSSize(width: ceil(10 * scale + labels + figures + 12 * scale), height: ceil(12 * scale + 20 * scale * CGFloat(lines.count)))
        case .graphs:
            let tile = tileSize(), gap = 6 * scale
            let columns = min(2, lines.count), rows = (lines.count + 1) / 2
            return NSSize(width: ceil(tile.width * CGFloat(columns) + gap * CGFloat(columns - 1) + 16 * scale),
                          height: ceil(tile.height * CGFloat(rows) + gap * CGFloat(rows - 1) + 16 * scale))
        }
    }

    // MARK: Colours

    private func labelColour(_ line: OverlayLine) -> NSColor {
        switch colours {
        case .baro: return line.colour
        case .white: return NSColor.white.withAlphaComponent(0.65)
        case .green: return NSColor(hex: 0x39ff88).withAlphaComponent(0.75)
        }
    }

    private func figureColour(_ figure: OverlayFigure) -> NSColor {
        switch colours {
        case .baro: return figure.alert >= 0.9 ? NSColor(hex: 0xff5a5f) : figure.alert >= 0.7 ? Palette.amber : .white
        case .white: return .white
        case .green: return NSColor(hex: 0x39ff88)
        }
    }

    // MARK: Drawing

    override func draw(_ dirtyRect: NSRect) {
        guard !lines.isEmpty else { return }
        switch layout {
        case .strip: drawStrip()
        case .list: drawList()
        case .graphs: drawGraphs()
        }
        if showsFrame {
            let outline = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 8 * scale, yRadius: 8 * scale)
            outline.setLineDash([4, 3], count: 2, phase: 0)
            outline.lineWidth = 1
            NSColor.white.withAlphaComponent(0.8).setStroke()
            outline.stroke()
        }
    }

    private func box(_ rect: NSRect) {
        guard background > 0.01 else { return }
        NSColor.black.withAlphaComponent(background).setFill()
        NSBezierPath(roundedRect: rect, xRadius: 8 * scale, yRadius: 8 * scale).fill()
    }

    @discardableResult
    private func text(_ string: String, at point: NSPoint, font: NSFont, colour: NSColor, kern: CGFloat = 0,
                      alignRight: Bool = false) -> CGFloat {
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.65)
        shadow.shadowBlurRadius = 2 * scale
        shadow.shadowOffset = NSSize(width: 0, height: -1)
        let attributed = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: colour, .shadow: shadow, .kern: kern])
        let width = ceil(attributed.size().width)
        attributed.draw(at: NSPoint(x: alignRight ? point.x - width : point.x, y: point.y))
        return width
    }

    @discardableResult
    private func figures(_ figures: [OverlayFigure], at point: NSPoint, alignRight: Bool = false) -> CGFloat {
        var x = alignRight ? point.x - figuresWidth(figures) : point.x
        let start = x
        for figure in figures {
            x += text(figure.text, at: NSPoint(x: x, y: point.y), font: valueFont, colour: figureColour(figure)) + 6 * scale
        }
        return x - start - 6 * scale
    }

    /// A: one line across, the strip's short figures.
    private func drawStrip() {
        box(bounds)
        var x = 12 * scale
        let labelY = (bounds.height - labelFont.ascender + labelFont.descender) / 2 - 0.5
        let valueY = (bounds.height - valueFont.ascender + valueFont.descender) / 2 - 0.5
        for (index, line) in lines.enumerated() {
            x += text(line.label, at: NSPoint(x: x, y: labelY), font: labelFont, colour: labelColour(line), kern: labelKern) + 6 * scale
            x += figures(line.short, at: NSPoint(x: x, y: valueY))
            if index < lines.count - 1 {
                NSColor.white.withAlphaComponent(0.22).setFill()
                NSRect(x: x + stripGap / 2, y: bounds.height * 0.27, width: 1, height: bounds.height * 0.46).fill()
                x += stripGap
            }
        }
    }

    /// B: a box with one line per group.
    private func drawList() {
        box(bounds)
        let labelColumn = (lines.map(labelWidth).max() ?? 0) + 12 * scale
        let rowHeight = 20 * scale
        for (index, line) in lines.enumerated() {
            let top = 6 * scale + CGFloat(index) * rowHeight
            text(line.label, at: NSPoint(x: 10 * scale, y: top + 3 * scale), font: labelFont, colour: labelColour(line), kern: labelKern)
            figures(line.parts, at: NSPoint(x: 10 * scale + labelColumn, y: top + 1 * scale))
        }
    }

    /// C: a tile per group with the last minute's graph.
    private func drawGraphs() {
        box(bounds)
        let tile = tileSize(), gap = 6 * scale
        for (index, line) in lines.enumerated() {
            let column = index % 2, row = index / 2
            let origin = NSPoint(x: 8 * scale + CGFloat(column) * (tile.width + gap), y: 8 * scale + CGFloat(row) * (tile.height + gap))
            let rect = NSRect(origin: origin, size: tile)
            NSColor.white.withAlphaComponent(0.07).setFill()
            NSBezierPath(roundedRect: rect, xRadius: 5 * scale, yRadius: 5 * scale).fill()
            text(line.label, at: NSPoint(x: rect.minX + 7 * scale, y: rect.minY + 6 * scale), font: labelFont,
                 colour: labelColour(line), kern: labelKern)
            figures(line.short, at: NSPoint(x: rect.maxX - 7 * scale, y: rect.minY + 3.5 * scale), alignRight: true)
            let values = graphs[line.label] ?? []
            guard values.count > 1 else { continue }
            let chart = NSRect(x: rect.minX + 7 * scale, y: rect.minY + 24 * scale, width: rect.width - 14 * scale, height: 26 * scale)
            let top = line.graphFixed ? 1 : max(values.max() ?? 1, 1)
            let path = NSBezierPath()
            for (step, value) in values.enumerated() {
                let point = NSPoint(x: chart.minX + CGFloat(step) / CGFloat(max(59, values.count - 1)) * chart.width,
                                    y: chart.maxY - CGFloat(min(1, max(0, value / top))) * chart.height)
                step == 0 ? path.move(to: point) : path.line(to: point)
            }
            let area = path.copy() as! NSBezierPath
            area.line(to: NSPoint(x: path.currentPoint.x, y: chart.maxY))
            area.line(to: NSPoint(x: chart.minX, y: chart.maxY))
            area.close()
            labelColour(line).withAlphaComponent(0.22).setFill()
            area.fill()
            path.lineWidth = 1.5 * scale
            path.lineJoinStyle = .round
            labelColour(line).setStroke()
            path.stroke()
        }
    }
}
