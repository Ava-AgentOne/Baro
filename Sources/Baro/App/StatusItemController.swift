import AppKit

/// The icon in the menu bar. A click opens the menu.
final class StatusItemController {
    private let item: NSStatusItem
    private let cpu: CPUModule
    private var shownSignature: [Int] = []
    private var shownValue = ""

    init(cpu: CPUModule, menu: NSMenu) {
        self.cpu = cpu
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

        // Only hand macOS a new image when it would look different: on a quiet Mac many
        // seconds look the same, and every new image is repainted on each screen's menu bar.
        switch style {
        case .graph:
            let signature = IconRenderer.graphSignature(cpu.history.values, plain: plain)
            if signature != shownSignature {
                button.image = IconRenderer.movingGraph(cpu.history.values, plain: plain)
                shownSignature = signature
            }
        case .cores:
            let groups = cpu.coresByGroup
            let signature = IconRenderer.coreSignature(groups, plain: plain)
            if signature != shownSignature {
                button.image = IconRenderer.coreBars(groups, plain: plain)
                shownSignature = signature
            }
        }

        // What VoiceOver reads for the icon: the CPU use it shows. (The temperature is no longer
        // read while the menu is closed, so it would be an old one.)
        let value = "CPU \(Format.percent(cpu.total))"
        if value != shownValue {
            button.setAccessibilityValue(value)
            shownValue = value
        }
    }
}
