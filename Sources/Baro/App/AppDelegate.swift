import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var sampler: Sampler?
    private var statusItem: StatusItemController?
    private var menuController: MenuController?
    private var temperatures: Temperatures?
    private var settingsWindow: SettingsWindowController?
    private var updater: Updater?
    private var updateWindow: UpdateWindowController?
    private var defaultsObserver: NSObjectProtocol?
    private var stopSignal: DispatchSourceSignal?
    private var overlay: OverlayController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let profile = HardwareProfile.read()
        Settings.applyAppearance()
        let temperatures = Temperatures(profile: profile)
        temperatures.discover()   // first launch on a Mac: finds the sensors in the background
        let modules = ModuleRegistry.makeModules(profile: profile, temperatures: temperatures)
        guard let cpu = modules.compactMap({ $0 as? CPUModule }).first else { return }

        let network = modules.compactMap { $0 as? NetworkModule }.first
        let menuController = MenuController(profile: profile, modules: modules)
        let statusItem = StatusItemController(cpu: cpu, network: network, menu: menuController.menu)
        // Both icon styles (moving graph, core bars) only need the CPU while the menu is closed;
        // the network speeds, when switched on, need the network module too.
        let iconModules: () -> [TelemetryModule] = {
            var list: [TelemetryModule] = [cpu]
            if Settings.networkInMenuBar, let network { list.append(network) }
            return list
        }
        let sampler = Sampler(modules: modules, iconModules: iconModules())

        menuController.onOpen = { [weak sampler] in sampler?.setLevel(.menu) }
        menuController.onClose = { [weak sampler] in sampler?.setLevel(.icon) }
        menuController.onPanelChange = { [weak sampler] moduleID in sampler?.setPanel(moduleID) }
        // New versions (Phase 5): the line in the menu, the update window, Settings' section.
        let updater = Updater()
        let updateWindow = UpdateWindowController(updater: updater)
        updater.onShowWindow = { [weak updateWindow] activate in updateWindow?.show(activate: activate) }
        updater.onReleaseChange = { [weak updater, weak menuController] in
            menuController?.showUpdate(version: updater?.release?.version)
        }
        menuController.onOpenUpdate = { [weak updateWindow] in updateWindow?.show(activate: true) }
        let settingsWindow = SettingsWindowController(profile: profile, updater: updater) { [weak updateWindow] in
            updateWindow?.show(activate: true)
        }
        menuController.onOpenSettings = { [weak settingsWindow] in settingsWindow?.show() }
        // The game overlay (2026-12-11, for 1.0): the shortcut, the menu line and Settings show it.
        let overlay = OverlayController(modules: modules, sampler: sampler)
        overlay.onShownChange = { [weak menuController] shown in
            menuController?.setOverlay(shown: shown, shortcut: OverlaySettings.hotKey.text)
        }
        menuController.onToggleOverlay = { [weak overlay] in overlay?.toggle() }
        settingsWindow.onVisibleChange = { [weak overlay] open in overlay?.isArranging = open }
        if CommandLine.arguments.contains("--test-overlay") {   // a test switch: shown at launch, capturable
            overlay.allowsCapture = true
            overlay.toggle()
        }
        // A changed setting shows straight away: the icon now, not at the next tick, and the
        // light/dark choice in the Settings window, the menu and the side panels.
        defaultsObserver = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification,
                                                                  object: nil, queue: .main) { [weak statusItem, weak menuController, weak sampler, weak updater, weak overlay] _ in
            sampler?.setIconModules(iconModules())   // network speeds switched on or off
            statusItem?.refresh()
            Settings.applyAppearance()
            menuController?.applyAppearance()
            sampler?.reschedule()   // a new refresh speed takes effect now, not at the old time
            MainActor.assumeIsolated { updater?.settingsChanged() }   // checks switched on or off
            overlay?.settingsChanged()
            menuController?.setOverlay(shown: OverlaySettings.shown, shortcut: OverlaySettings.hotKey.text)
        }
        sampler.onTick = { [weak statusItem, weak menuController, weak overlay] in
            statusItem?.refresh()
            menuController?.refreshIfOpen()
            overlay?.refresh()
        }
        sampler.start()
        updater.start()
        // The graphs' day of readings is saved every 5 minutes and when Baro quits (2026-12-07).
        HistoryStore.shared.startSaving()
        // Stopped from the command line (`pkill`, as `build.sh --install` does), Baro gets SIGTERM,
        // which skips applicationWillTerminate: save then too, and stop.
        signal(SIGTERM, SIG_IGN)
        let stopSignal = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        stopSignal.setEventHandler {
            HistoryStore.shared.save()
            exit(0)
        }
        stopSignal.resume()
        self.stopSignal = stopSignal

        self.overlay = overlay
        self.temperatures = temperatures
        self.settingsWindow = settingsWindow
        self.updater = updater
        self.updateWindow = updateWindow
        self.sampler = sampler
        self.statusItem = statusItem
        self.menuController = menuController
    }

    func applicationWillTerminate(_ notification: Notification) {
        HistoryStore.shared.save()
    }

    /// Baro has no Dock icon, so opening it again (from Applications or Spotlight)
    /// while it runs brings up its Settings window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settingsWindow?.show()
        return true
    }
}
