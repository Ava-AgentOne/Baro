import AppKit
import SwiftUI

/// The Settings window (menu › Settings…, ⌘,). Every change applies at once.
final class SettingsWindowController {
    private var window: NSWindow?
    private let coreGroupSizes: [Int]
    private let chip: String
    private let updater: Updater
    private let openUpdate: () -> Void
    /// True as the window opens, false as it closes.
    var onVisibleChange: ((Bool) -> Void)?
    private var closeObserver: NSObjectProtocol?

    init(profile: HardwareProfile, updater: Updater, openUpdate: @escaping () -> Void) {
        coreGroupSizes = profile.coreGroups.map(\.cores)
        chip = profile.chip
        self.updater = updater
        self.openUpdate = openUpdate
    }

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: SettingsView(coreGroupSizes: coreGroupSizes, chip: chip,
                                                                     updater: updater, openUpdate: openUpdate))
            // The window takes its size from the SwiftUI content (without this it opened
            // as a bare title bar).
            hosting.sizingOptions = [.preferredContentSize]
            let window = NSWindow(contentViewController: hosting)
            window.title = "Baro Settings"
            window.styleMask = [.titled, .closable]
            window.setContentSize(hosting.view.fittingSize)
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
            closeObserver = NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: window,
                                                                   queue: .main) { [weak self] _ in self?.onVisibleChange?(false) }
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
        onVisibleChange?(true)
    }
}

struct SettingsView: View {
    let coreGroupSizes: [Int]
    let chip: String
    @ObservedObject var updater: Updater
    let openUpdate: () -> Void
    /// 0: Baro's own settings; 1: the game overlay's (since 1.0.0).
    @State private var tab: Int

    init(coreGroupSizes: [Int], chip: String, updater: Updater, openUpdate: @escaping () -> Void, tab: Int = 0) {
        self.coreGroupSizes = coreGroupSizes
        self.chip = chip
        self.updater = updater
        self.openUpdate = openUpdate
        _tab = State(initialValue: tab)
    }

    @AppStorage(Settings.Key.iconStyle) private var iconStyle = IconStyle.graph.rawValue
    @AppStorage(Settings.Key.plainIcon) private var plainIcon = false
    @AppStorage(Settings.Key.refreshInterval) private var refreshInterval = 1.0
    @AppStorage(Settings.Key.networkInMenuBar) private var networkInMenuBar = false
    @AppStorage(Settings.Key.networkInBytes) private var networkInBytes = false
    @AppStorage(Settings.Key.appearance) private var appearance = "auto"
    @AppStorage(Settings.Key.checkForUpdates) private var checkForUpdates = true
    @State private var openAtLogin = LoginItem.isEnabled
    @State private var loginNote: String?

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    /// Two parts since 1.0 (2026-12-11): Baro's own settings, and the game overlay's, chosen with a
    /// two-part switch at the top (a tab view's tabs came out blank in the README's picture).
    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $tab) {
                Text("Baro").tag(0)
                Text("Game overlay").tag(1)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .padding(.top, 14)
            if tab == 0 { general } else { OverlaySettingsView() }
        }
    }

    private var general: some View {
        Form {
            Section("Menu bar") {
                Picker("Style", selection: $iconStyle) {
                    styleChoice("Moving graph", note: "CPU use over the last few seconds", image: graphPreview)
                        .tag(IconStyle.graph.rawValue)
                    styleChoice("Core bars", note: "One bar per core, coloured by how busy it is", image: coresPreview)
                        .tag(IconStyle.cores.rawValue)
                }
                .pickerStyle(.radioGroup)
                Picker("Colour", selection: $plainIcon) {
                    Text("Colour").tag(false)
                    Text("Plain, like Apple's icons").tag(true)
                }
                .pickerStyle(.radioGroup)
                // "Refresh", not "Updates" (until 0.8.0): that word now means new versions of Baro.
                Picker("Refresh", selection: $refreshInterval) {
                    Text("Every second").tag(1.0)
                    Text("Every 2 seconds").tag(2.0)
                    Text("Every 5 seconds").tag(5.0)
                }
                Toggle(isOn: $networkInMenuBar) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Network speeds")
                        Text("Upload and download, beside the icon").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Section("Menu and panels") {
                Picker("Appearance", selection: $appearance) {
                    Text("Automatic").tag("auto")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                .pickerStyle(.segmented)
                // Asked for 2026-12-08: bits by default, bytes as the other choice. The menu bar's
                // speeds follow it too.
                Picker(selection: $networkInBytes) {
                    Text("Kbit/s, Mbit/s").tag(false)
                    Text("KB/s, MB/s").tag(true)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Network speeds in")
                        Text("Also beside the icon").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Section("General") {
                Toggle("Open Baro at login", isOn: $openAtLogin)
                if let loginNote {
                    Text(loginNote).font(.callout).foregroundStyle(.secondary)
                }
            }
            Section("Software update") {
                Toggle("Check for new versions automatically", isOn: $checkForUpdates)
                UpdateStatusRow(updater: updater, openUpdate: openUpdate)
            }
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Baro \(version)").font(.headline)
                    Text("Reads \(chip)'s own sensors and counters. Nothing about your Mac is sent anywhere: to look for new versions, Baro only downloads a small file from its GitHub page.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        // The appearance applies through AppDelegate's settings observer (windows and menus).
        .onChange(of: openAtLogin) {
            loginNote = LoginItem.set(openAtLogin)
            openAtLogin = LoginItem.isEnabled || (openAtLogin && loginNote != nil)
        }
    }

    private func styleChoice(_ title: String, note: String, image: NSImage) -> some View {
        HStack(spacing: 10) {
            Image(nsImage: image)
                .frame(width: 68, height: 22, alignment: .leading)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                Text(note).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    /// Sample pictures of each icon style, in colour or plain as currently chosen.
    private var graphPreview: NSImage {
        IconRenderer.movingGraph([0.08, 0.12, 0.1, 0.18, 0.15, 0.3, 0.45, 0.62, 0.75, 0.5, 0.35, 0.22, 0.15, 0.12, 0.1, 0.09],
                                 plain: plainIcon)
    }

    private var coresPreview: NSImage {
        let pattern = [0.45, 0.2, 0.7, 0.1, 0.35, 0.55, 0.15, 0.3]
        let groups = coreGroupSizes.enumerated().map { group, count in
            (0..<count).map { pattern[($0 + group * 3) % pattern.count] * (group == 0 ? 1 : 0.6) }
        }
        return IconRenderer.coreBars(groups.isEmpty ? [[0.3, 0.5, 0.2]] : groups, plain: plainIcon)
    }
}

/// The Software update section's second line: what the last check found, with Check Now, or
/// Install… once a newer version waits (it opens the update window).
struct UpdateStatusRow: View {
    @ObservedObject var updater: Updater
    let openUpdate: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(headline)
                if let detail {
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if updater.release != nil {
                Button("Install…", action: openUpdate)
            } else {
                Button("Check Now") { updater.checkNow() }
                    .disabled(updater.checkState == .checking)
            }
        }
    }

    private var headline: String {
        if let release = updater.release { return "Baro \(release.version) is ready" }
        switch updater.checkState {
        case .checking: return "Checking…"
        case .failed(let message): return message
        case .done: return "Baro \(updater.currentVersion) is the newest version"
        case .notYet: return "You have Baro \(updater.currentVersion)"
        }
    }

    private var detail: String? {
        if updater.release != nil { return "You have \(updater.currentVersion)" }
        if updater.checkState == .checking { return nil }
        guard let last = updater.lastCheck else { return "Not checked yet" }
        return (updater.checkState == .done ? "Checked " : "Last checked ") + Self.when(last)
    }

    /// "today at 10:42", "yesterday at 18:05", or the date.
    static func when(_ date: Date) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        if Calendar.current.isDateInToday(date) { return "today at \(time)" }
        if Calendar.current.isDateInYesterday(date) { return "yesterday at \(time)" }
        return date.formatted(date: .abbreviated, time: .shortened)
    }
}
