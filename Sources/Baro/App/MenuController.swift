import AppKit
import ObjectiveC

/// Builds the menu from the modules and keeps it live while it is open.
final class MenuController: NSObject, NSMenuDelegate {
    let menu = NSMenu()
    var onOpen: (() -> Void)?
    var onClose: (() -> Void)?
    var onPanelChange: ((String?) -> Void)?
    var onOpenSettings: (() -> Void)?
    var onOpenUpdate: (() -> Void)?
    var onToggleOverlay: (() -> Void)?
    private var overlayLine: MenuActionView?

    private struct Row {
        let module: TelemetryModule
        let item: NSMenuItem
        let view: MenuRowView
        let panelMenu: NSMenu
        let panelView: NSView?
    }
    private var rows: [Row] = []
    private var updateItem: NSMenuItem?
    private var openPanelID: String?
    private(set) var isOpen = false

    init(profile: HardwareProfile, modules: [TelemetryModule]) {
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false

        let header = NSMenuItem()
        header.view = MenuHeaderView(title: profile.modelName, subtitle: profile.summaryLine)
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(Self.divider())

        for module in modules {
            let view = MenuRowView(title: module.title, icon: module.rowIcon, summary: module.row)
            let item = NSMenuItem(title: module.title, action: nil, keyEquivalent: "")
            item.view = view
            item.isEnabled = true

            // The side panel: a one-item submenu, so it opens when the mouse rests on the row.
            let panelMenu = NSMenu(title: module.title)
            panelMenu.delegate = self
            panelMenu.autoenablesItems = false
            let panelItem = NSMenuItem()
            let panelView = module.makePanelView()
            if let panelView {
                panelItem.view = panelView
            } else {
                panelItem.title = "The \(module.title) panel arrives in Phase 3"
            }
            panelItem.isEnabled = false
            panelMenu.addItem(panelItem)
            Self.removeEdgeSpacing(panelMenu)
            item.submenu = panelMenu

            menu.addItem(item)
            rows.append(Row(module: module, item: item, view: view, panelMenu: panelMenu, panelView: panelView))
        }

        menu.addItem(Self.divider())
        // The game overlay (2026-12-11): shown or hidden here as with its shortcut.
        let overlay = NSMenuItem(title: "Show game overlay", action: nil, keyEquivalent: "")
        let overlayLine = MenuActionView(title: "Show game overlay", shortcut: OverlaySettings.hotKey.text, roundBottom: false) { [weak self] in
            DispatchQueue.main.async { self?.onToggleOverlay?() }
        }
        overlay.view = overlayLine
        menu.addItem(overlay)
        self.overlayLine = overlayLine
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        settings.view = MenuActionView(title: "Settings…", shortcut: "⌘,", roundBottom: false) { [weak self] in
            self?.openSettings()
        }
        menu.addItem(settings)
        let quit = NSMenuItem(title: "Quit Baro", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        quit.view = MenuActionView(title: "Quit Baro", shortcut: "⌘Q", roundBottom: true) {
            NSApp.terminate(nil)
        }
        menu.addItem(quit)
        Self.removeEdgeSpacing(menu)
        applyAppearance()
    }

    /// Light, dark or automatic, as chosen in Settings. A menu opened from the menu bar takes
    /// its look from the menu bar, not from the app: with Dark chosen on a light Mac the menu
    /// stayed light (found 2026-12-05). So the menu and every side panel get the look
    /// themselves; nil (Automatic) leaves it to macOS.
    func applyAppearance() {
        let chosen = Settings.chosenAppearance
        guard menu.appearance?.name != chosen?.name else { return }
        menu.appearance = chosen
        for row in rows { row.panelMenu.appearance = chosen }
    }

    /// macOS adds a few points of its own glass above the first item and below the last of
    /// every menu. Baro paints a solid background, so that strip showed as a see-through
    /// line (2026-12-05). NSMenu's private `_setHasPadding:onEdge:` switches it off; if a future
    /// macOS drops that switch, the menus just keep the strip.
    private static func removeEdgeSpacing(_ menu: NSMenu) {
        let selector = NSSelectorFromString("_setHasPadding:onEdge:")
        guard menu.responds(to: selector), let method = class_getInstanceMethod(NSMenu.self, selector) else { return }
        typealias SetPadding = @convention(c) (NSMenu, Selector, Bool, UInt) -> Void
        let setPadding = unsafeBitCast(method_getImplementation(method), to: SetPadding.self)
        for edge in [NSRectEdge.minY, NSRectEdge.maxY] {
            setPadding(menu, selector, false, edge.rawValue)
        }
    }

    /// The whole menu sits on the same solid background as the side panels (2026-12-05),
    /// so even the dividing lines are drawn by Baro instead of on macOS's glass.
    private static func divider() -> NSMenuItem {
        let item = NSMenuItem()
        item.view = MenuSeparatorView()
        item.isEnabled = false
        return item
    }

    /// The line under the header while a newer version waits (Phase 5); nil takes it away.
    func showUpdate(version: String?) {
        if let version {
            if let banner = updateItem?.view as? UpdateBannerView {
                banner.version = version
            } else {
                let item = NSMenuItem(title: "", action: #selector(openUpdate), keyEquivalent: "")
                item.target = self
                item.view = UpdateBannerView(version: version) { [weak self] in self?.openUpdate() }
                menu.insertItem(item, at: 1)   // right under the header
                updateItem = item
            }
            updateItem?.title = "Baro \(version) is ready. Install…"   // what VoiceOver reads
        } else if let item = updateItem {
            menu.removeItem(item)
            updateItem = nil
        }
    }

    @objc private func openUpdate() {
        DispatchQueue.main.async { [weak self] in self?.onOpenUpdate?() }
    }

    @objc private func openSettings() {
        // Let the menu finish closing first, then bring the window forward.
        DispatchQueue.main.async { [weak self] in self?.onOpenSettings?() }
    }

    /// "Show game overlay" or "Hide game overlay", with the shortcut beside it.
    func setOverlay(shown: Bool, shortcut: String) {
        overlayLine?.title = shown ? "Hide game overlay" : "Show game overlay"
        overlayLine?.shortcut = shortcut
        overlayLine?.enclosingMenuItem?.title = overlayLine?.title ?? ""
    }

    func refreshIfOpen() {
        guard isOpen else { return }
        refreshRows()
        if let openPanelID, let row = rows.first(where: { $0.module.id == openPanelID }) {
            row.panelView?.needsDisplay = true
        }
    }

    private func refreshRows() {
        for row in rows {
            let summary = row.module.row
            row.view.summary = summary
            row.item.title = "\(row.module.title) \(summary.value)"   // what VoiceOver reads
        }
    }

    // MARK: NSMenuDelegate

    func menuWillOpen(_ menu: NSMenu) {
        if menu === self.menu {
            isOpen = true
            onOpen?()      // reads every module straight away
            refreshRows()
            // A row with nothing to show right now (no device with a battery) hides until next time.
            for row in rows where row.item.isHidden == row.module.isShown { row.item.isHidden = !row.module.isShown }
            for row in rows { (row.panelView as? CardPanelView)?.fitToContent() }
        } else if let row = rows.first(where: { $0.panelMenu === menu }) {
            openPanelID = row.module.id
            onPanelChange?(row.module.id)
            (row.panelView as? CardPanelView)?.panelDidOpen()
            row.panelView?.needsDisplay = true
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        if menu === self.menu {
            isOpen = false
            openPanelID = nil
            onClose?()
        } else if let row = rows.first(where: { $0.panelMenu === menu }) {
            openPanelID = nil
            onPanelChange?(nil)
            (row.panelView as? CardPanelView)?.panelDidClose()
        }
    }

    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        // Rows draw their own highlight, so repaint them as it moves.
        guard menu === self.menu else { return }
        for item in menu.items { item.view?.needsDisplay = true }
    }
}
