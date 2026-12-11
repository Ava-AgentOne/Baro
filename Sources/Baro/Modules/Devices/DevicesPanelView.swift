import AppKit

/// The Devices side panel (2026-12-10, pictures: Design/devices): each device with its charge and
/// what it is doing. The charge graph under the list was taken out on request (2026-12-11). Its
/// height follows the number of devices, set each time the menu opens.
final class DevicesPanelView: CardPanelView {
    private weak var module: DevicesModule?

    init(module: DevicesModule) {
        self.module = module
        super.init(height: Self.height(devices: module.devices.count))
    }

    required init?(coder: NSCoder) {
        fatalError("Panels are built in code")
    }

    private static func listHeight(_ count: Int) -> CGFloat { 16 + 50 * CGFloat(max(1, count)) }
    private static func height(devices count: Int) -> CGFloat { 36 + listHeight(count) + 10 }

    override func fitToContent() {
        guard let module else { return }
        let height = Self.height(devices: module.devices.count)
        if abs(frame.height - height) > 0.5 { setFrameSize(NSSize(width: frame.width, height: height)) }
    }

    override func drawContent() {
        guard let module else { return }
        let ink = NSColor.labelColor, ink2 = NSColor.secondaryLabelColor
        let devices = module.devices
        drawTitle("Devices", detail: "\(devices.count) connected")

        // Card 1: each device, its charge and what it is doing.
        let y: CGFloat = 36
        let listHeight = Self.listHeight(devices.count)
        card(top: y, height: listHeight)
        if devices.isEmpty {
            PanelDrawing.text("No device with a battery is connected", x: left, y: y + 24, font: PanelDrawing.smallFont,
                              color: ink2, maxWidth: contentWidth)
        }
        for (index, device) in devices.enumerated() {
            let top = y + 10 + CGFloat(index) * 50
            let colour = DevicesModule.colour(device)
            let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
                .applying(NSImage.SymbolConfiguration(paletteColors: [colour]))
            if let symbol = NSImage(systemSymbolName: device.symbol, accessibilityDescription: device.kind.rawValue)?
                .withSymbolConfiguration(configuration) {
                symbol.draw(in: NSRect(x: left + (18 - symbol.size.width) / 2, y: top + (18 - symbol.size.height) / 2,
                                       width: symbol.size.width, height: symbol.size.height))
            }
            let percentWidth = PanelDrawing.text(Format.percent(device.level), x: right, y: top, font: PanelDrawing.numberFont,
                                                 color: ink, align: .right)
            PanelDrawing.text(device.name, x: left + 26, y: top, font: PanelDrawing.labelFont, color: ink,
                              maxWidth: contentWidth - 26 - percentWidth - 6)
            PanelDrawing.bar(NSRect(x: left + 26, y: top + 21, width: contentWidth - 26, height: 5), fraction: device.level,
                             track: Palette.empty, fill: colour)
            PanelDrawing.text(DevicesModule.state(device), x: left + 26, y: top + 29, font: PanelDrawing.captionFont,
                              color: device.isLow ? Palette.red : ink2, maxWidth: contentWidth - 26)
        }
    }
}
