import AppKit
import SwiftUI

/// The Settings window (menu › Settings…, ⌘,). Every change applies at once.
final class SettingsWindowController {
    private var window: NSWindow?
    private let coreGroupSizes: [Int]
    private let chip: String

    init(profile: HardwareProfile) {
        coreGroupSizes = profile.coreGroups.map(\.cores)
        chip = profile.chip
    }

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: SettingsView(coreGroupSizes: coreGroupSizes, chip: chip))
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
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

struct SettingsView: View {
    let coreGroupSizes: [Int]
    let chip: String

    @AppStorage(Settings.Key.iconStyle) private var iconStyle = IconStyle.graph.rawValue
    @AppStorage(Settings.Key.plainIcon) private var plainIcon = false
    @AppStorage(Settings.Key.refreshInterval) private var refreshInterval = 1.0
    @AppStorage(Settings.Key.appearance) private var appearance = "auto"
    @State private var openAtLogin = LoginItem.isEnabled
    @State private var loginNote: String?

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    var body: some View {
        Form {
            Section("Menu bar icon") {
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
                Picker("Updates", selection: $refreshInterval) {
                    Text("Every second").tag(1.0)
                    Text("Every 2 seconds").tag(2.0)
                    Text("Every 5 seconds").tag(5.0)
                }
            }
            Section("Menu and panels") {
                Picker("Appearance", selection: $appearance) {
                    Text("Automatic").tag("auto")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                .pickerStyle(.segmented)
            }
            Section("General") {
                Toggle("Open Baro at login", isOn: $openAtLogin)
                if let loginNote {
                    Text(loginNote).font(.callout).foregroundStyle(.secondary)
                }
            }
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Baro \(version)").font(.headline)
                    Text("Reads \(chip)'s own sensors and counters. Nothing leaves your Mac.")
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
                .frame(width: 60, height: 18, alignment: .leading)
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
