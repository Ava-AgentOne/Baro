import AppKit
import GameController
import IOKit.ps

/// One earbud of a pair, as macOS names it ("Part Identifier"). Both earbuds together come as one
/// entry with no part; apart (one in the case, one out), each comes on its own, under the same name
/// (2026-12-16).
enum DevicePart: String {
    case left = "Left", right = "Right"
}

/// What a battery belongs to, for its icon and its word.
enum DeviceKind: String {
    case mouse = "Mouse", keyboard = "Keyboard", trackpad = "Trackpad", controller = "Controller"
    case headphones = "Headphones", earbudsCase = "Case", other = "Device"

    /// From the name first, then from the category macOS gives: macOS called a Bluetooth keyboard a
    /// "Mouse" (2026-12-10), and its input parts were the same as the mouse's.
    static func of(name: String, category: String?) -> DeviceKind {
        let lower = name.lowercased()
        func has(_ words: [String]) -> Bool { words.contains { lower.contains($0) } }
        if has(["case"]) && has(["airpods", "buds", "beats"]) { return .earbudsCase }
        if has(["airpods", "beats", "buds", "headphone", "headset", "earphone"]) { return .headphones }
        if has(["keyboard", "tkl", "keys"]) { return .keyboard }
        if has(["trackpad"]) { return .trackpad }
        if has(["controller", "gamepad", "dualsense", "dualshock", "xbox", "joy-con"]) { return .controller }
        if has(["mouse", "mx anywhere", "mx master", "mx vertical"]) { return .mouse }
        let category = category?.lowercased() ?? ""
        if category.contains("battery case") { return .earbudsCase }
        if category.contains("head") || category.contains("audio") { return .headphones }
        if category.contains("keyboard") { return .keyboard }
        if category.contains("trackpad") { return .trackpad }
        if category.contains("game") || category.contains("controller") { return .controller }
        if category.contains("mouse") { return .mouse }
        return .other
    }

    /// The word in "lowest: keyboard".
    var word: String {
        switch self {
        case .earbudsCase: return "earbuds case"
        default: return rawValue.lowercased()
        }
    }

    /// Its symbol, the first of the fitting ones this Mac has: one earbud for a part of a pair.
    func symbol(for name: String, part: DevicePart? = nil) -> String {
        let lower = name.lowercased()
        let choices: [String]
        switch self {
        case .mouse: choices = ["computermouse"]
        case .keyboard: choices = ["keyboard"]
        case .trackpad: choices = ["rectangle.and.hand.point.up.left"]
        case .controller: choices = ["gamecontroller"]
        case .headphones where part != nil:
            let side = part == .left ? "left" : "right"
            choices = lower.contains("airpods pro") ? ["airpodpro.\(side)", "airpod.\(side)", "headphones"]
                : ["airpod.\(side)", "headphones"]
        case .headphones:
            choices = lower.contains("airpods pro") ? ["airpodspro", "airpods", "headphones"]
                : lower.contains("airpods max") ? ["airpodsmax", "headphones"]
                : lower.contains("airpods") ? ["airpods", "headphones"] : ["headphones"]
        case .earbudsCase:
            choices = lower.contains("pro") ? ["airpodspro.chargingcase.wireless", "airpods.chargingcase", "headphones"]
                : ["airpods.chargingcase", "headphones"]
        case .other: choices = ["dot.radiowaves.left.and.right"]
        }
        return choices.first { NSImage(systemSymbolName: $0, accessibilityDescription: nil) != nil } ?? "battery.100percent"
    }
}

/// One device's battery.
struct DeviceBattery {
    let id: String
    let name: String          // the device's own name, which can hold its owner's: shown in the app only
    let kind: DeviceKind
    let symbol: String
    let level: Double         // 0–1
    let charging: Bool
    let warnLevel: Double     // macOS warns from here (its "Low Warn Level": 20%)
    let connection: String    // "Bluetooth", "USB" or ""
    var part: DevicePart? = nil

    var isLow: Bool { !charging && level <= warnLevel }

    /// The word after its state: "Left earbud" for one earbud of a pair, else its kind ("Mouse").
    var label: String {
        guard let part else { return kind.rawValue }
        return "\(part.rawValue) \(kind == .headphones ? "earbud" : kind.word)"
    }

    /// The word in "lowest: right earbud".
    var word: String { part == nil ? kind.word : label.lowercased() }
}

/// The batteries of other devices (2026-12-10): mice, keyboards, trackpads, headphones and game
/// controllers.
///
/// - macOS's list of accessory power sources, the one `pmset -g accps` shows: name, charge, the
///   level it warns at, charging, connection. The public call lists only the Mac's own battery; this
///   one, `IOPSCopyPowerSourcesByType`, isn't in Apple's published headers, so it is looked up while
///   running, and a macOS without it simply shows no devices. One read: 0.06 ms of processor time.
///   Here it listed a Bluetooth LE mouse and keyboard, and AirPods: the earbuds together, the case on
///   its own; with one earbud out of the case, the left and the right each on its own (2026-12-16),
///   all under one name, told apart by their "Part Identifier" and listed left, right, then case.
/// - Game controllers through Apple's game controller support (`GCController`), unless the list
///   above has them already. Not tried yet: no controller was connected.
enum DeviceBatteries {
    private typealias ByType = @convention(c) (Int32) -> Unmanaged<CFTypeRef>?
    private static let copyByType: ByType? = {
        guard let symbol = dlsym(dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW),
                                 "IOPSCopyPowerSourcesByType") else { return nil }
        return unsafeBitCast(symbol, to: ByType.self)
    }()

    static func read() -> [DeviceBattery] {
        let listed = accessories()
        let names = Set(listed.map { $0.name.lowercased() })
        return listed + controllers().filter { !names.contains($0.name.lowercased()) }
    }

    private static func accessories() -> [DeviceBattery] {
        // 4: every kind of source (on this Mac 3 gave only the Mac's own battery).
        guard let copyByType, let info = copyByType(4)?.takeRetainedValue() else { return [] }
        let list = IOPSCopyPowerSourcesList(info).takeRetainedValue() as [CFTypeRef]
        var groups: [String] = []   // each device's parts share a group, in the order macOS lists them
        let found = list.compactMap { source -> (battery: DeviceBattery, group: Int, rank: Int)? in
            guard let item = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  item["Type"] as? String == "Accessory Source",
                  item["Is Present"] as? Bool ?? true,
                  let name = item["Name"] as? String, !name.isEmpty,
                  let capacity = item["Current Capacity"] as? Int else { return nil }
            let maximum = max(1, item["Max Capacity"] as? Int ?? 100)
            let partID = item["Part Identifier"] as? String
            let part = partID.flatMap(DevicePart.init(rawValue:))
            let kind = partID == "Case" ? .earbudsCase : DeviceKind.of(name: name, category: item["Accessory Category"] as? String)
            let transport = (item["Transport Type"] as? String ?? "").lowercased()
            let id = item["Accessory Identifier"] as? String
                ?? (item["Group Identifier"] as? String).map { "\($0) \(item["Part Identifier"] as? String ?? "")" }
                ?? name
            let battery = DeviceBattery(id: id, name: name, kind: kind, symbol: kind.symbol(for: name, part: part),
                                        level: min(1, max(0, Double(capacity) / Double(maximum))),
                                        charging: item["Is Charging"] as? Bool ?? (item["Power Source State"] as? String == "AC Power"),
                                        warnLevel: Double(item["Low Warn Level"] as? Int ?? 20) / 100,
                                        connection: transport.contains("bluetooth") ? "Bluetooth" : transport.contains("usb") ? "USB" : "",
                                        part: part)
            let group = item["Group Identifier"] as? String ?? id
            if !groups.contains(group) { groups.append(group) }
            // A pair as Apple's Batteries widget shows it: left, right, then the case.
            let rank = part == .left ? 0 : part == .right ? 1 : kind == .earbudsCase ? 3 : 2
            return (battery, groups.firstIndex(of: group) ?? 0, rank)
        }
        return found.enumerated().sorted { a, b in
            (a.element.group, a.element.rank, a.offset) < (b.element.group, b.element.rank, b.offset)
        }.map(\.element.battery)
    }

    private static func controllers() -> [DeviceBattery] {
        GCController.controllers().enumerated().compactMap { index, controller -> DeviceBattery? in
            guard let battery = controller.battery, battery.batteryState != .unknown || battery.batteryLevel > 0 else { return nil }
            let name = controller.vendorName ?? "Game controller"
            return DeviceBattery(id: "controller \(name) \(index)", name: name, kind: .controller,
                                 symbol: DeviceKind.controller.symbol(for: name),
                                 level: Double(min(1, max(0, battery.batteryLevel))),
                                 charging: battery.batteryState == .charging, warnLevel: 0.2, connection: "")
        }
    }
}
