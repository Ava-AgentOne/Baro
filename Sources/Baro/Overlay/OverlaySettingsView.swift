import AppKit
import Carbon.HIToolbox
import SwiftUI

/// Settings › Game overlay (2026-12-11, pictures: Design/overlay). Every change shows on the
/// overlay at once (through the settings observer); while this window is open it can be dragged.
struct OverlaySettingsView: View {
    @AppStorage(OverlaySettings.Key.shown) private var shown = false
    @AppStorage(OverlaySettings.Key.layout) private var layout = OverlayLayout.list.rawValue
    @AppStorage(OverlaySettings.Key.position) private var position = OverlayPosition.topLeft.rawValue
    @AppStorage(OverlaySettings.Key.size) private var size = 1
    @AppStorage(OverlaySettings.Key.background) private var background = 0.45
    @AppStorage(OverlaySettings.Key.colours) private var colours = OverlayColours.baro.rawValue
    @AppStorage(OverlaySettings.Key.refresh) private var refresh = 1.0
    @AppStorage(OverlaySettings.Key.inRecordings) private var inRecordings = false
    @State private var order = OverlaySettings.order
    @State private var off = OverlaySettings.off
    @State private var fpsCounter = AppleFPSCounter.isOn
    @State private var screenAllowed = FrameCounter.isAllowed

    var body: some View {
        Form {
            Section("Game overlay") {
                Toggle(isOn: $shown) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Show the overlay")
                        Text("Floats over your game; clicks go straight through to it").font(.caption).foregroundStyle(.secondary)
                    }
                }
                LabeledContent("Shortcut") { ShortcutRecorder() }
                Picker("Layout", selection: $layout) {
                    ForEach(OverlayLayout.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
                Picker(selection: $position) {
                    ForEach(OverlayPosition.allCases.filter { $0 != .custom || position == OverlayPosition.custom.rawValue }) {
                        Text($0.title).tag($0.rawValue)
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Position")
                        Text("Or drag it while this window is open").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Picker("Size", selection: $size) {
                    Text("Small").tag(0)
                    Text("Medium").tag(1)
                    Text("Large").tag(2)
                }
                .pickerStyle(.segmented)
                LabeledContent("Background") {
                    Slider(value: $background, in: 0...0.9).frame(width: 190)
                }
                Picker("Colours", selection: $colours) {
                    ForEach(OverlayColours.allCases) { Text($0.title).tag($0.rawValue) }
                }
                Picker("Refresh", selection: $refresh) {
                    Text("Twice a second").tag(0.5)
                    Text("Every second").tag(1.0)
                    Text("Every 2 seconds").tag(2.0)
                }
                Toggle("Show in screenshots and recordings", isOn: $inRecordings)
            }
            Section("Readings, in this order") {
                ForEach(Array(order.enumerated()), id: \.element) { index, reading in
                    HStack {
                        Toggle(reading.title, isOn: Binding(get: { !off.contains(reading) }, set: { on in
                            if on { off.remove(reading) } else { off.insert(reading) }
                            OverlaySettings.off = off
                            // FPS counts the screen's frames: macOS asks for Screen Recording once.
                            if on, reading == .fps, !FrameCounter.isAllowed { allowScreen() }
                        }))
                        .toggleStyle(.checkbox)
                        Spacer()
                        Button { move(index, by: -1) } label: { Image(systemName: "chevron.up") }
                            .buttonStyle(.borderless).disabled(index == 0).help("Move up")
                        Button { move(index, by: 1) } label: { Image(systemName: "chevron.down") }
                            .buttonStyle(.borderless).disabled(index == order.count - 1).help("Move down")
                    }
                }
            }
            Section("Frames per second") {
                LabeledContent {
                    if screenAllowed {
                        Text("Allowed").foregroundStyle(.secondary)
                    } else {
                        Button("Allow…") { allowScreen() }
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Baro's FPS reading")
                        Text("Counts the new frames your screen shows each second: a full-screen game's frame rate, up to your display's refresh rate. It needs the Screen Recording permission, which macOS may ask for again after a Baro update.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Toggle(isOn: $fpsCounter) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Apple's FPS counter in games")
                        Text("macOS's own counter, in the game's corner, for games opened after you switch it on. Until you log out.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .onChange(of: fpsCounter) { AppleFPSCounter.set(fpsCounter) }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440, height: 660)
        // Back from System Settings: whether Screen Recording is allowed now.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            screenAllowed = FrameCounter.isAllowed
        }
    }

    /// macOS's question the first time; System Settings' Screen Recording list after that.
    private func allowScreen() {
        if !FrameCounter.askPermission() { FrameCounter.openPrivacySettings() }
        screenAllowed = FrameCounter.isAllowed
    }

    private func move(_ index: Int, by step: Int) {
        let target = index + step
        guard order.indices.contains(target) else { return }
        order.swapAt(index, target)
        OverlaySettings.order = order
    }
}

/// The shortcut's button: click it, then type the new shortcut (it needs ⌘, ⌥ or ⌃; Esc keeps the old one).
struct ShortcutRecorder: View {
    @AppStorage(OverlaySettings.Key.hotKeyText) private var text = "⌃⌥⌘O"
    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        Button(recording ? "Type the shortcut…" : text) { recording ? stop() : start() }
            .font(.system(.body, design: .rounded).weight(.medium))
    }

    private func start() {
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == UInt16(kVK_Escape) {
                stop()
                return nil
            }
            let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
            guard !flags.intersection([.command, .option, .control]).isEmpty else {
                NSSound.beep()
                return nil
            }
            var modifiers = 0
            if flags.contains(.command) { modifiers |= cmdKey }
            if flags.contains(.option) { modifiers |= optionKey }
            if flags.contains(.control) { modifiers |= controlKey }
            if flags.contains(.shift) { modifiers |= shiftKey }
            let symbols = (flags.contains(.control) ? "⌃" : "") + (flags.contains(.option) ? "⌥" : "")
                + (flags.contains(.shift) ? "⇧" : "") + (flags.contains(.command) ? "⌘" : "")
            OverlaySettings.setHotKey(code: UInt32(event.keyCode), modifiers: UInt32(modifiers),
                                      text: symbols + Self.keyName(event))
            stop()
            return nil
        }
    }

    private func stop() {
        recording = false
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private static func keyName(_ event: NSEvent) -> String {
        let named: [Int: String] = [kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
                                    kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
                                    kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫",
                                    kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_DownArrow: "↓", kVK_UpArrow: "↑"]
        if let name = named[Int(event.keyCode)] { return name }
        return (event.charactersIgnoringModifiers ?? "?").uppercased()
    }
}
