import AppKit

/// Drawing pieces shared by the side panels (flipped coordinates: y grows downward).
enum PanelDrawing {
    enum Align { case left, center, right }

    static let titleFont = NSFont.systemFont(ofSize: 15, weight: .bold)
    static let labelFont = NSFont.systemFont(ofSize: 12, weight: .semibold)
    static let bodyFont = NSFont.systemFont(ofSize: 13)
    static let smallFont = NSFont.systemFont(ofSize: 12)
    static let captionFont = NSFont.systemFont(ofSize: 11)
    static let captionBold = NSFont.systemFont(ofSize: 11, weight: .semibold)
    static let numberFont = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
    static let dialFont = NSFont.systemFont(ofSize: 22, weight: .bold)

    /// Draws text with its top at `y`; `x` is its left edge, centre or right edge.
    @discardableResult
    static func text(_ string: String, x: CGFloat, y: CGFloat, font: NSFont, color: NSColor,
                     align: Align = .left, maxWidth: CGFloat? = nil) -> CGFloat {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        let attributed = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: style])
        var width = ceil(attributed.size().width)
        if let maxWidth { width = min(width, maxWidth) }
        let left: CGFloat
        switch align {
        case .left: left = x
        case .center: left = x - width / 2
        case .right: left = x - width
        }
        attributed.draw(with: NSRect(x: left, y: y, width: width, height: ceil(font.ascender - font.descender) + 2),
                         options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
        return width
    }

    /// How solid a side panel's own background is. macOS draws menus on frosted glass that,
    /// in light mode especially, lets the wallpaper show strongly around the cards; the panels
    /// paint over it (2026-12-05, on request). 1 hides the glass completely.
    static let panelOpacity: CGFloat = 0.97

    /// The panel's own background: light grey (dark: near-black) under the cards.
    static func panelBackground(_ rect: NSRect) {
        solidBackground(rect, topRadius: 10, bottomRadius: 10)
    }

    /// The same solid background for one piece of the main menu: the top piece rounds its
    /// top corners, the bottom piece its bottom corners, the ones in between round none.
    static func solidBackground(_ rect: NSRect, topRadius: CGFloat, bottomRadius: CGFloat) {
        let dark = NSAppearance.currentDrawing().bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        NSColor(hex: dark ? 0x1c1c1e : 0xebebee, alpha: panelOpacity).setFill()
        let path = NSBezierPath()   // flipped view: minY is the top edge
        path.move(to: NSPoint(x: rect.minX, y: rect.minY + topRadius))
        if topRadius > 0 {
            path.appendArc(from: NSPoint(x: rect.minX, y: rect.minY), to: NSPoint(x: rect.minX + topRadius, y: rect.minY), radius: topRadius)
            path.line(to: NSPoint(x: rect.maxX - topRadius, y: rect.minY))
            path.appendArc(from: NSPoint(x: rect.maxX, y: rect.minY), to: NSPoint(x: rect.maxX, y: rect.minY + topRadius), radius: topRadius)
        } else {
            path.line(to: NSPoint(x: rect.minX, y: rect.minY))
            path.line(to: NSPoint(x: rect.maxX, y: rect.minY))
        }
        if bottomRadius > 0 {
            path.line(to: NSPoint(x: rect.maxX, y: rect.maxY - bottomRadius))
            path.appendArc(from: NSPoint(x: rect.maxX, y: rect.maxY), to: NSPoint(x: rect.maxX - bottomRadius, y: rect.maxY), radius: bottomRadius)
            path.line(to: NSPoint(x: rect.minX + bottomRadius, y: rect.maxY))
            path.appendArc(from: NSPoint(x: rect.minX, y: rect.maxY), to: NSPoint(x: rect.minX, y: rect.maxY - bottomRadius), radius: bottomRadius)
        } else {
            path.line(to: NSPoint(x: rect.maxX, y: rect.maxY))
            path.line(to: NSPoint(x: rect.minX, y: rect.maxY))
        }
        path.close()
        path.fill()
    }

    /// How solid the cards are: 1 hides what is behind the menu completely, 0 shows it all.
    /// Made less see-through on request (2026-12-05); before that the cards were white at
    /// 4–9% (dark) and 62–92% (light).
    static let cardOpacity: CGFloat = 0.92

    /// A raised card behind one section of a panel: a soft top-to-bottom shading, a hairline
    /// edge, a light line along the top edge and a faint shade along the bottom, so it reads
    /// as a slightly lifted tile in both light and dark menus.
    static func card(_ rect: NSRect, radius: CGFloat = 9) {
        let dark = NSAppearance.currentDrawing().bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let shape = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)

        // Body: lighter at the top, a touch darker at the bottom (flipped view: 90° runs downward).
        // Dark: a grey a little lighter than the menu, so the card still stands out.
        let top = dark ? NSColor(hex: 0x3a3a3e, alpha: cardOpacity) : NSColor(hex: 0xffffff, alpha: cardOpacity)
        let bottom = dark ? NSColor(hex: 0x2e2e32, alpha: cardOpacity) : NSColor(hex: 0xf4f4f6, alpha: cardOpacity)
        NSGradient(starting: top, ending: bottom)?.draw(in: shape, angle: 90)

        // Hairline edge.
        let edge = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: radius - 0.5, yRadius: radius - 0.5)
        edge.lineWidth = 1
        (dark ? NSColor.white.withAlphaComponent(0.10) : NSColor.black.withAlphaComponent(0.08)).setStroke()
        edge.stroke()

        // Light catching the top edge, a faint shade on the bottom edge: the 3D touch.
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect: NSRect(x: rect.minX, y: rect.minY, width: rect.width, height: radius)).addClip()
        let highlight = NSBezierPath(roundedRect: rect.insetBy(dx: 1.5, dy: 1.5), xRadius: radius - 1.5, yRadius: radius - 1.5)
        highlight.lineWidth = 1
        (dark ? NSColor.white.withAlphaComponent(0.12) : NSColor.white).setStroke()
        highlight.stroke()
        NSGraphicsContext.restoreGraphicsState()

        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect: NSRect(x: rect.minX, y: rect.maxY - radius, width: rect.width, height: radius)).addClip()
        let shade = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: radius - 0.5, yRadius: radius - 0.5)
        shade.lineWidth = 1
        (dark ? NSColor.black.withAlphaComponent(0.35) : NSColor.black.withAlphaComponent(0.10)).setStroke()
        shade.stroke()
        NSGraphicsContext.restoreGraphicsState()
    }

    /// A half-circle dial, open at the bottom: a track, then parts laid end to end with a
    /// small gap between them. `center` is the middle of the dial's flat bottom edge.
    static func dial(center: NSPoint, radius: CGFloat = 56, lineWidth: CGFloat = 11,
                     track: NSColor, parts: [(fraction: Double, color: NSColor)]) {
        func arc(_ from: Double, _ to: Double) -> NSBezierPath {
            let path = NSBezierPath()
            // Flipped view: 180° is the left end, 270° the top, 360° the right end.
            path.appendArc(withCenter: center, radius: radius, startAngle: 180 + 180 * from,
                           endAngle: 180 + 180 * to, clockwise: false)
            path.lineWidth = lineWidth
            path.lineCapStyle = .butt
            return path
        }
        track.setStroke()
        arc(0, 1).stroke()
        let gap = Double(2 / radius) / .pi   // 2 points, as a share of the half circle
        var start = 0.0
        for part in parts where part.fraction > 0.002 {
            let end = min(1, start + part.fraction)
            let shownStart = start == 0 ? 0 : start + gap / 2
            let shownEnd = end >= 1 ? 1 : end - gap / 2
            if shownEnd > shownStart {
                part.color.setStroke()
                arc(shownStart, shownEnd).stroke()
            }
            start = end
        }
    }

    /// A filled legend dot, or a ring for "empty" parts.
    static func dot(x: CGFloat, centerY: CGFloat, color: NSColor, ring: Bool = false) {
        let rect = NSRect(x: x, y: centerY - 4, width: 8, height: 8)
        if ring {
            let path = NSBezierPath(ovalIn: rect.insetBy(dx: 0.75, dy: 0.75))
            path.lineWidth = 1.5
            color.setStroke()
            path.stroke()
        } else {
            color.setFill()
            NSBezierPath(ovalIn: rect).fill()
        }
    }

    /// A thin horizontal bar with a track.
    static func bar(_ rect: NSRect, fraction: Double, track: NSColor, fill: NSColor) {
        track.setFill()
        NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2).fill()
        let fraction = CGFloat(min(1, max(0, fraction)))
        guard fraction > 0 else { return }
        let filled = NSRect(x: rect.minX, y: rect.minY, width: max(rect.height, rect.width * fraction), height: rect.height)
        fill.setFill()
        NSBezierPath(roundedRect: filled, xRadius: rect.height / 2, yRadius: rect.height / 2).fill()
    }

    /// A line over a 0–1 scale with a light wash beneath and a dot on the newest value.
    /// `slots` fixes the spacing so a short history grows in from the right.
    static func lineChart(_ values: [Double], slots: Int, in rect: NSRect, color: NSColor, wash: NSColor, baseline: NSColor) {
        baseline.setFill()
        NSRect(x: rect.minX, y: rect.maxY - 0.5, width: rect.width, height: 1).fill()
        guard !values.isEmpty, slots > 1 else { return }
        let inner = rect.insetBy(dx: 5, dy: 4)
        let step = inner.width / CGFloat(slots - 1)
        let first = slots - values.count
        let points = values.enumerated().map { index, value in
            NSPoint(x: inner.minX + CGFloat(first + index) * step,
                    y: inner.maxY - CGFloat(min(1, max(0, value))) * inner.height)
        }
        if points.count > 1 {
            let area = NSBezierPath()
            area.move(to: NSPoint(x: points[0].x, y: inner.maxY))
            points.forEach { area.line(to: $0) }
            area.line(to: NSPoint(x: points[points.count - 1].x, y: inner.maxY))
            area.close()
            wash.setFill()
            area.fill()

            let line = NSBezierPath()
            line.move(to: points[0])
            points.dropFirst().forEach { line.line(to: $0) }
            line.lineWidth = 2
            line.lineJoinStyle = .round
            line.lineCapStyle = .round
            color.setStroke()
            line.stroke()
        }
        if let last = points.last {
            color.setFill()
            NSBezierPath(ovalIn: NSRect(x: last.x - 3.5, y: last.y - 3.5, width: 7, height: 7)).fill()
        }
    }

    /// Several lines on one 0–1 scale (e.g. user and system CPU); a wash under the first.
    static func lines(_ series: [(values: [Double], color: NSColor)], slots: Int, in rect: NSRect,
                      wash: NSColor, baseline: NSColor) {
        baseline.setFill()
        NSRect(x: rect.minX, y: rect.maxY - 0.5, width: rect.width, height: 1).fill()
        guard slots > 1 else { return }
        let inner = rect.insetBy(dx: 5, dy: 4)
        let step = inner.width / CGFloat(slots - 1)
        for (index, line) in series.enumerated() where !line.values.isEmpty {
            let first = slots - line.values.count
            let points = line.values.enumerated().map { offset, value in
                NSPoint(x: inner.minX + CGFloat(first + offset) * step,
                        y: inner.maxY - CGFloat(min(1, max(0, value))) * inner.height)
            }
            if points.count > 1 {
                if index == 0 {
                    let area = NSBezierPath()
                    area.move(to: NSPoint(x: points[0].x, y: inner.maxY))
                    points.forEach { area.line(to: $0) }
                    area.line(to: NSPoint(x: points[points.count - 1].x, y: inner.maxY))
                    area.close()
                    wash.setFill()
                    area.fill()
                }
                let path = NSBezierPath()
                path.move(to: points[0])
                points.dropFirst().forEach { path.line(to: $0) }
                path.lineWidth = 2
                path.lineJoinStyle = .round
                path.lineCapStyle = .round
                line.color.setStroke()
                path.stroke()
            }
            if let last = points.last {
                line.color.setFill()
                NSBezierPath(ovalIn: NSRect(x: last.x - 3.5, y: last.y - 3.5, width: 7, height: 7)).fill()
            }
        }
    }

    // MARK: Graphs placed by time (the range switch, 2026-12-07)

    /// Where a reading's time falls across a graph showing `range` up to `now`.
    static func timeX(_ time: Date, range: GraphRange, now: Date, in rect: NSRect) -> CGFloat {
        let fraction = 1 - now.timeIntervalSince(time) / range.seconds
        return rect.minX + CGFloat(min(1, max(0, fraction))) * rect.width
    }

    /// Readings missing for longer than this are a gap (the Mac was asleep), not a slope.
    static func isGap(_ earlier: Date, _ later: Date, range: GraphRange) -> Bool {
        later.timeIntervalSince(earlier) > max(range.step * 2.5, 30)
    }

    /// Lines on a 0–1 scale, each reading placed by its time, broken where readings are missing;
    /// a wash under the first and a dot on its newest reading. Returns each reading's x (hover).
    @discardableResult
    static func timeLines(_ points: [GraphSeries.Point], channels: [(index: Int, color: NSColor)], range: GraphRange,
                          now: Date, in rect: NSRect, wash: NSColor, baseline: NSColor) -> [CGFloat] {
        baseline.setFill()
        NSRect(x: rect.minX, y: rect.maxY - 0.5, width: rect.width, height: 1).fill()
        let inner = rect.insetBy(dx: 5, dy: 4)
        let xs = points.map { timeX($0.time, range: range, now: now, in: inner) }
        for (number, channel) in channels.enumerated() {
            var runs: [[NSPoint]] = [], run: [NSPoint] = []
            for (index, point) in points.enumerated() where channel.index < point.values.count {
                if index > 0, isGap(points[index - 1].time, point.time, range: range), !run.isEmpty {
                    runs.append(run)
                    run = []
                }
                let value = CGFloat(min(1, max(0, point.values[channel.index])))
                run.append(NSPoint(x: xs[index], y: inner.maxY - value * inner.height))
            }
            if !run.isEmpty { runs.append(run) }
            for run in runs {
                if number == 0, run.count > 1 {
                    let area = NSBezierPath()
                    area.move(to: NSPoint(x: run[0].x, y: inner.maxY))
                    run.forEach { area.line(to: $0) }
                    area.line(to: NSPoint(x: run[run.count - 1].x, y: inner.maxY))
                    area.close()
                    wash.setFill()
                    area.fill()
                }
                let path = NSBezierPath()
                path.move(to: run[0])
                run.dropFirst().forEach { path.line(to: $0) }
                if run.count == 1 { path.line(to: NSPoint(x: run[0].x + 0.5, y: run[0].y)) }
                path.lineWidth = 2
                path.lineJoinStyle = .round
                path.lineCapStyle = .round
                channel.color.setStroke()
                path.stroke()
            }
            if let last = runs.last?.last {
                channel.color.setFill()
                NSBezierPath(ovalIn: NSRect(x: last.x - 3.5, y: last.y - 3.5, width: 7, height: 7)).fill()
            }
        }
        return xs
    }

    /// Two channels as bars from a middle line (the first up, the second down), each placed by its
    /// time; the scale fits the busiest moment shown, never less than `floor`. Returns each bar's
    /// middle (hover).
    @discardableResult
    static func timeMirroredBars(_ points: [GraphSeries.Point], range: GraphRange, now: Date, in rect: NSRect,
                                 upColor: NSColor, downColor: NSColor, middle: NSColor, floor: Double) -> [CGFloat] {
        let ups = points.map { $0.values.first ?? 0 }, downs = points.map { $0.values.count > 1 ? $0.values[1] : 0 }
        let scale = max(floor, (ups + downs).max() ?? 0)
        let half = rect.height / 2 - 1
        middle.setFill()
        NSRect(x: rect.minX, y: rect.midY - 0.5, width: rect.width, height: 1).fill()
        let slot = rect.width / 60
        let barWidth = max(1, slot - 1.5)
        var xs: [CGFloat] = []
        for (index, point) in points.enumerated() {
            let x = max(rect.minX + barWidth / 2, timeX(point.time, range: range, now: now, in: rect) - slot / 2)
            xs.append(x)
            let upHeight = CGFloat(ups[index] / scale) * half
            let downHeight = CGFloat(downs[index] / scale) * half
            if upHeight >= 0.5 {
                upColor.setFill()
                NSBezierPath(roundedRect: NSRect(x: x - barWidth / 2, y: rect.midY - 1 - upHeight, width: barWidth, height: upHeight),
                             xRadius: 1, yRadius: 1).fill()
            }
            if downHeight >= 0.5 {
                downColor.setFill()
                NSBezierPath(roundedRect: NSRect(x: x - barWidth / 2, y: rect.midY + 1, width: barWidth, height: downHeight),
                             xRadius: 1, yRadius: 1).fill()
            }
        }
        return xs
    }

    /// Reads go up from the middle line, writes go down; newest on the right. The scale
    /// fits the busiest moment shown, but never less than `floor` so a quiet disk looks quiet.
    static func mirroredBars(up: [Double], down: [Double], slots: Int, in rect: NSRect,
                             upColor: NSColor, downColor: NSColor, middle: NSColor, floor: Double) {
        let scale = max(floor, (up + down).max() ?? 0)
        let half = rect.height / 2 - 1
        middle.setFill()
        NSRect(x: rect.minX, y: rect.midY - 0.5, width: rect.width, height: 1).fill()
        guard slots > 0 else { return }
        let step = rect.width / CGFloat(slots)
        let barWidth = max(1, step - 2)
        let first = slots - up.count
        for index in up.indices {
            let x = rect.minX + CGFloat(first + index) * step + (step - barWidth) / 2
            let upHeight = CGFloat(up[index] / scale) * half
            let downHeight = index < down.count ? CGFloat(down[index] / scale) * half : 0
            if upHeight >= 0.5 {
                upColor.setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: rect.midY - 1 - upHeight, width: barWidth, height: upHeight),
                             xRadius: 1, yRadius: 1).fill()
            }
            if downHeight >= 0.5 {
                downColor.setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: rect.midY + 1, width: barWidth, height: downHeight),
                             xRadius: 1, yRadius: 1).fill()
            }
        }
    }

    /// One bar per core on a faint track, as wide as the room allows (at most 10 points), each
    /// in the colour `color` gives for its value.
    static func coreBars(_ values: [Double], x: CGFloat, y: CGFloat, maxWidth: CGFloat, height: CGFloat,
                         color: (Double) -> NSColor, track: NSColor) {
        guard !values.isEmpty else { return }
        let gap: CGFloat = values.count > 16 ? 2 : 3
        let barWidth = min(10, ((maxWidth - gap * CGFloat(values.count - 1)) / CGFloat(values.count)).rounded(.down))
        for (index, value) in values.enumerated() {
            let left = x + CGFloat(index) * (barWidth + gap)
            track.setFill()
            NSBezierPath(roundedRect: NSRect(x: left, y: y, width: barWidth, height: height), xRadius: 2, yRadius: 2).fill()
            let filled = max(1, CGFloat(min(1, max(0, value))) * height)
            color(value).setFill()
            NSBezierPath(roundedRect: NSRect(x: left, y: y + height - filled, width: barWidth, height: filled),
                         xRadius: 2, yRadius: 2).fill()
        }
    }

    /// "Label ........ value", with an optional coloured dot before the value.
    static func labelValue(_ label: String, _ value: String, left: CGFloat, right: CGFloat, y: CGFloat,
                           dot: NSColor? = nil) {
        text(label, x: left, y: y, font: smallFont, color: .labelColor)
        let width = text(value, x: right, y: y, font: numberFont, color: .labelColor, align: .right)
        if let dot { self.dot(x: right - width - 13, centerY: y + 8, color: dot) }
    }

    /// One row of a "busiest apps" list: icon, name, value on the right.
    static func appRow(_ app: AppUsage, value: String, x: CGFloat, y: CGFloat, width: CGFloat) {
        AppIcons.icon(for: app.bundlePath).draw(in: NSRect(x: x, y: y + 2, width: 18, height: 18))
        let valueWidth = text(value, x: x + width, y: y + 3, font: numberFont, color: .labelColor, align: .right)
        text(app.name, x: x + 27, y: y + 2, font: bodyFont, color: .labelColor, maxWidth: width - 27 - valueWidth - 8)
    }
}
