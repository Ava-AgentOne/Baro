import AppKit
import ServiceManagement

/// Baro's settings, kept in UserDefaults (domain com.avaagentone.baro).
/// The Settings window writes them; the icon, the clock and the appearance read them live.
enum Settings {
    enum Key {
        static let iconStyle = "iconStyle"              // "graph" or "cores"
        static let plainIcon = "plainIcon"              // Bool: black/white like Apple's icons
        static let refreshInterval = "refreshInterval"  // seconds between icon updates
        static let networkInMenuBar = "networkInMenuBar" // Bool: upload and download speeds beside the icon
        static let networkInBytes = "networkInBytes"    // Bool: network speeds in KB/s, MB/s (off: Kbit/s, Mbit/s)
        static let graphRange = "graphRange"            // the panels' graphs: 0 5 min, 1 hour, 2 12 hours, 3 a day
        static let appearance = "appearance"            // "auto", "light" or "dark"
        static let checkForUpdates = "checkForUpdates"  // Bool: look for new versions (on unless switched off)
        static let lastUpdateCheck = "lastUpdateCheck"  // Date of the last check that worked
        static let updateWindowShown = "updateWindowShown"  // the version whose window opened by itself
        static let updateAttempt = "updateAttempt"      // the version Baro quit to install
    }

    /// Whether Baro looks for new versions by itself (Settings › Software update). On at first.
    static var checkForUpdates: Bool {
        UserDefaults.standard.object(forKey: Key.checkForUpdates) as? Bool ?? true
    }

    /// Seconds between menu bar icon updates while the menu is closed (1, 2 or 5).
    static var refreshInterval: TimeInterval {
        let value = UserDefaults.standard.double(forKey: Key.refreshInterval)
        return [1, 2, 5].contains(value) ? value : 1
    }

    /// Whether the network speeds show in the menu bar, beside the icon. Off at first.
    static var networkInMenuBar: Bool {
        UserDefaults.standard.bool(forKey: Key.networkInMenuBar)
    }

    /// Network speeds in bytes (KB/s, MB/s) instead of bits (Kbit/s, Mbit/s). Off at first: since
    /// 2026-12-08 they show in bits, on request, with this choice in Settings.
    static var networkInBytes: Bool {
        UserDefaults.standard.bool(forKey: Key.networkInBytes)
    }

    /// The look chosen for the menu, side panels and Settings window; nil follows macOS.
    static var chosenAppearance: NSAppearance? {
        switch UserDefaults.standard.string(forKey: Key.appearance) {
        case "light": return NSAppearance(named: .aqua)
        case "dark": return NSAppearance(named: .darkAqua)
        default: return nil
        }
    }

    /// Light or dark windows (the Settings window), or whatever macOS uses. The menu ignores
    /// this: a menu opened from the menu bar takes its look from the menu bar, so
    /// `MenuController.applyAppearance()` gives the menus the chosen look themselves.
    static func applyAppearance() {
        let chosen = chosenAppearance
        if NSApp.appearance?.name != chosen?.name { NSApp.appearance = chosen }
    }
}

/// "Open Baro at login", through macOS's own login items (System Settings › General ›
/// Login Items lists it, and the switch can be turned off there too).
enum LoginItem {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// Turns it on or off; returns a plain message when macOS needs the person to approve it.
    static func set(_ enabled: Bool) -> String? {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            if SMAppService.mainApp.status == .requiresApproval {
                return "Allow Baro in System Settings › General › Login Items."
            }
            return "macOS didn't accept that change: \(error.localizedDescription)"
        }
        return SMAppService.mainApp.status == .requiresApproval
            ? "Allow Baro in System Settings › General › Login Items." : nil
    }
}
