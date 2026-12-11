import AppKit
import Carbon.HIToolbox

/// The game overlay's layouts (2026-12-11, pictures: Design/overlay). He liked all three, so each
/// is a choice; the list comes first.
enum OverlayLayout: String, CaseIterable, Identifiable {
    case strip, list, graphs
    var id: String { rawValue }
    var title: String {
        switch self {
        case .strip: return "Strip"
        case .list: return "List"
        case .graphs: return "Graphs"
        }
    }
}

/// Where on the screen it sits: a corner or an edge, or where it was dragged.
enum OverlayPosition: String, CaseIterable, Identifiable {
    case topLeft, topCenter, topRight, middleLeft, middleRight, bottomLeft, bottomCenter, bottomRight, custom
    var id: String { rawValue }
    var title: String {
        switch self {
        case .topLeft: return "Top left"
        case .topCenter: return "Top centre"
        case .topRight: return "Top right"
        case .middleLeft: return "Middle left"
        case .middleRight: return "Middle right"
        case .bottomLeft: return "Bottom left"
        case .bottomCenter: return "Bottom centre"
        case .bottomRight: return "Bottom right"
        case .custom: return "Where you dragged it"
        }
    }
}

/// Baro's colours (each reading's own, amber when busy, red near the limit), or one colour for all.
enum OverlayColours: String, CaseIterable, Identifiable {
    case baro, white, green
    var id: String { rawValue }
    var title: String {
        switch self {
        case .baro: return "Baro's: amber when busy, red near the limit"
        case .white: return "White"
        case .green: return "Green"
        }
    }
}

/// One reading the overlay can show.
enum OverlayReadingID: String, CaseIterable, Identifiable {
    case fps, cpuUse, cpuTemperature, cpuSpeed, gpuUse, gpuTemperature, memory, fans, network, controller, battery, clock
    var id: String { rawValue }

    var title: String {
        switch self {
        case .fps: return "Frames per second (FPS)"
        case .cpuUse: return "CPU use"
        case .cpuTemperature: return "CPU temperature"
        case .cpuSpeed: return "CPU speed"
        case .gpuUse: return "GPU use"
        case .gpuTemperature: return "GPU temperature"
        case .memory: return "Memory used"
        case .fans: return "Fans"
        case .network: return "Network"
        case .controller: return "Controller battery"
        case .battery: return "Mac battery"
        case .clock: return "Clock"
        }
    }

    /// Readings of one group that follow each other share a line: "CPU 34% 62° 4.2 GHz".
    var group: String {
        switch self {
        case .fps: return "FPS"
        case .cpuUse, .cpuTemperature, .cpuSpeed: return "CPU"
        case .gpuUse, .gpuTemperature: return "GPU"
        case .memory: return "RAM"
        case .fans: return "FANS"
        case .network: return "NET"
        case .controller: return "PAD"
        case .battery: return "BAT"
        case .clock: return "TIME"
        }
    }

    /// The module it comes from; the clock needs none.
    var moduleID: String? {
        switch self {
        case .cpuUse, .cpuTemperature, .cpuSpeed: return "cpu"
        case .gpuUse, .gpuTemperature: return "gpu"
        case .memory: return "memory"
        case .fans: return "fans"
        case .network: return "network"
        case .controller: return "devices"
        case .battery: return "battery"
        case .fps, .clock: return nil
        }
    }
}

/// The overlay's choices, in UserDefaults like Baro's other settings, read whenever it is drawn.
enum OverlaySettings {
    enum Key {
        static let shown = "overlayShown"              // Bool: showing now (false at every launch)
        static let layout = "overlayLayout"            // "strip", "list" or "graphs"
        static let order = "overlayOrder"              // [String]: every reading, in his order
        static let off = "overlayOff"                  // [String]: the readings switched off
        static let position = "overlayPosition"        // an OverlayPosition
        static let customX = "overlayX"                // where it was dragged: 0–1 across the screen
        static let customY = "overlayY"                // and 0–1 up it
        static let size = "overlaySize"                // 0 small, 1 medium, 2 large
        static let background = "overlayBackground"    // 0–0.9: how dark the box behind the text is
        static let colours = "overlayColours"          // an OverlayColours
        static let refresh = "overlayRefresh"          // seconds: 0.5, 1 or 2
        static let inRecordings = "overlayInRecordings" // Bool: show it in screenshots and recordings
        static let hotKeyCode = "overlayHotKeyCode"
        static let hotKeyModifiers = "overlayHotKeyModifiers"
        static let hotKeyText = "overlayHotKeyText"
    }

    private static var defaults: UserDefaults { .standard }

    static var shown: Bool {
        get { defaults.bool(forKey: Key.shown) }
        set { defaults.set(newValue, forKey: Key.shown) }
    }

    static var layout: OverlayLayout { OverlayLayout(rawValue: defaults.string(forKey: Key.layout) ?? "") ?? .list }

    /// Every reading in his order; one added in a later version goes at the end.
    static var order: [OverlayReadingID] {
        get {
            let saved = (defaults.stringArray(forKey: Key.order) ?? []).compactMap(OverlayReadingID.init(rawValue:))
            return saved + OverlayReadingID.allCases.filter { !saved.contains($0) }
        }
        set { defaults.set(newValue.map(\.rawValue), forKey: Key.order) }
    }

    /// The readings switched off: at first the Mac's battery (a game is mostly played plugged in) and
    /// FPS (it needs the Screen Recording permission).
    static var off: Set<OverlayReadingID> {
        get {
            guard let saved = defaults.stringArray(forKey: Key.off) else { return [.battery, .fps] }
            return Set(saved.compactMap(OverlayReadingID.init(rawValue:)))
        }
        set { defaults.set(newValue.map(\.rawValue).sorted(), forKey: Key.off) }
    }

    static var shownReadings: [OverlayReadingID] {
        let off = self.off
        return order.filter { !off.contains($0) }
    }

    static var position: OverlayPosition { OverlayPosition(rawValue: defaults.string(forKey: Key.position) ?? "") ?? .topLeft }

    /// Where it was dragged, as 0–1 across and up the screen (nil: never dragged).
    static var custom: NSPoint? {
        guard defaults.object(forKey: Key.customX) != nil else { return nil }
        return NSPoint(x: defaults.double(forKey: Key.customX), y: defaults.double(forKey: Key.customY))
    }

    static func setCustom(_ point: NSPoint) {
        defaults.set(Double(point.x), forKey: Key.customX)
        defaults.set(Double(point.y), forKey: Key.customY)
        defaults.set(OverlayPosition.custom.rawValue, forKey: Key.position)
    }

    static var scale: CGFloat {
        let size = defaults.object(forKey: Key.size) as? Int ?? 1
        return [0.85, 1, 1.25][min(2, max(0, size))]
    }

    static var background: Double {
        min(0.9, max(0, defaults.object(forKey: Key.background) as? Double ?? 0.45))
    }

    static var colours: OverlayColours { OverlayColours(rawValue: defaults.string(forKey: Key.colours) ?? "") ?? .baro }

    static var refresh: TimeInterval {
        let value = defaults.double(forKey: Key.refresh)
        return [0.5, 1, 2].contains(value) ? value : 1
    }

    static var inRecordings: Bool { defaults.bool(forKey: Key.inRecordings) }

    /// The shortcut: ⌃⌥⌘O until he records another (key code, Carbon modifiers, what to show).
    static var hotKey: (code: UInt32, modifiers: UInt32, text: String) {
        guard let text = defaults.string(forKey: Key.hotKeyText) else {
            return (UInt32(kVK_ANSI_O), UInt32(controlKey | optionKey | cmdKey), "⌃⌥⌘O")
        }
        return (UInt32(defaults.integer(forKey: Key.hotKeyCode)), UInt32(defaults.integer(forKey: Key.hotKeyModifiers)), text)
    }

    static func setHotKey(code: UInt32, modifiers: UInt32, text: String) {
        defaults.set(Int(code), forKey: Key.hotKeyCode)
        defaults.set(Int(modifiers), forKey: Key.hotKeyModifiers)
        defaults.set(text, forKey: Key.hotKeyText)
    }
}

/// Apple's own frame-rate counter in games (the Metal Performance HUD): Apple's documented switch,
/// `MTL_HUD_ENABLED`, set for the whole login session with `launchctl`. Games opened afterwards show
/// it in a corner; Baro can't count a game's frames itself. It lasts until logout.
enum AppleFPSCounter {
    static var isOn: Bool {
        launchctl(["getenv", "MTL_HUD_ENABLED"]).trimmingCharacters(in: .whitespacesAndNewlines) == "1"
    }

    static func set(_ on: Bool) {
        _ = launchctl(on ? ["setenv", "MTL_HUD_ENABLED", "1"] : ["unsetenv", "MTL_HUD_ENABLED"])
    }

    private static func launchctl(_ arguments: [String]) -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = arguments
        let output = Pipe()
        process.standardOutput = output
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return ""
        }
        return String(data: output.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    }
}
