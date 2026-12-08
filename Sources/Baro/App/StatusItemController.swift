import AppKit

/// The icon in the menu bar: the CPU bars, and the network speeds right beside them when
/// switched on in Settings. A click opens the menu.
///
/// The speeds are drawn into the same item as the bars (2026-12-07): as a second item, macOS put
/// them on the wrong side of the bars on one display and out of sight on a full menu bar (behind
/// the camera notch) on the other, and the two items shared one menu.
final class StatusItemController {
    private let item: NSStatusItem
    private let cpu: CPUModule
    private let network: NetworkModule?
    private var shownSignature: [Int] = []
    private var shownSpeeds: [String] = []
    private var shownValue = ""

    init(cpu: CPUModule, network: NetworkModule?, menu: NSMenu) {
        self.cpu = cpu
        self.network = network
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.autosaveName = "Baro"
        item.menu = menu
        item.button?.imagePosition = .imageOnly
        item.button?.setAccessibilityTitle("Baro")
        refresh()
    }

    func refresh() {
        guard let button = item.button else { return }
        let style = IconStyle.current
        // Chosen in Settings (Colour or Plain); stored as `plainIcon`.
        let plain = UserDefaults.standard.bool(forKey: "plainIcon")
        let speeds = Settings.networkInMenuBar ? network : nil

        // Only hand macOS a new image when it would look different: on a quiet Mac many
        // seconds look the same, and every new image is repainted on each screen's menu bar.
        let signature: [Int]
        switch style {
        case .graph: signature = IconRenderer.graphSignature(cpu.history.values, plain: plain)
        case .cores: signature = IconRenderer.coreSignature(cpu.coresByGroup, plain: plain)
        }
        let speedSignature = speeds.map {
            IconRenderer.speedSignature(up: $0.upRate, down: $0.downRate, plain: plain)
        } ?? []
        if signature != shownSignature || speedSignature != shownSpeeds {
            let bars: NSImage
            switch style {
            case .graph: bars = IconRenderer.movingGraph(cpu.history.values, plain: plain)
            case .cores: bars = IconRenderer.coreBars(cpu.coresByGroup, plain: plain)
            }
            if let speeds {
                let text = IconRenderer.networkSpeeds(up: speeds.upRate, down: speeds.downRate, plain: plain)
                button.image = IconRenderer.side(by: bars, text, plain: plain)
            } else {
                button.image = bars
            }
            shownSignature = signature
            shownSpeeds = speedSignature
        }

        // What VoiceOver reads for the icon: the CPU use it shows, and the speeds when they show.
        // (The temperature is no longer read while the menu is closed, so it would be an old one.)
        var value = "CPU \(Format.percent(cpu.total))"
        if let speeds {
            value += ", download \(Format.networkRate(speeds.downRate)), upload \(Format.networkRate(speeds.upRate))"
        }
        if value != shownValue {
            button.setAccessibilityValue(value)
            shownValue = value
        }
    }
}
