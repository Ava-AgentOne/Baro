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
        drawContent()
    }

    /// Each panel draws its title and cards here, on top of the solid background.
    func drawContent() {}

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
