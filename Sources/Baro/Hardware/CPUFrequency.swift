import Foundation
import IOKit

/// How fast each core cluster has been running, from macOS's own performance counters
/// (IOReport; no admin rights). Method from Mac Status (2026-11-10).
///
/// IOReport says how long each core spent at each speed step; the chip's device tree (its
/// "pmgr" node) lists the megahertz of every step. A cluster's speed is the time-weighted
/// average of its steps while it was working. A step table is used only when its length
/// matches the number of steps IOReport reports, so a chip that lays its tables out
/// differently shows no speed rather than a wrong one.
final class CPUFrequency {
    struct Cluster {
        let type: String    // "P", "M", "E"…: the device tree's cluster type
        let index: Int      // cluster number within its type
        let mhz: Double?    // average while working; nil if unknown or idle the whole time
        let busy: Double    // working time in the window, to weight averages
    }

    private typealias CopyChannels = @convention(c) (CFString?, CFString?, UInt64, UInt64, UInt64) -> Unmanaged<CFMutableDictionary>?
    private typealias CreateSubscription = @convention(c) (UnsafeRawPointer?, CFMutableDictionary,
        UnsafeMutablePointer<Unmanaged<CFMutableDictionary>?>?, UInt64, CFTypeRef?) -> OpaquePointer?
    private typealias CreateSamples = @convention(c) (OpaquePointer, CFMutableDictionary, CFTypeRef?) -> Unmanaged<CFDictionary>?
    private typealias CreateDelta = @convention(c) (CFDictionary, CFDictionary, CFTypeRef?) -> Unmanaged<CFDictionary>?
    private typealias GetString = @convention(c) (CFDictionary) -> Unmanaged<CFString>?
    private typealias StateCount = @convention(c) (CFDictionary) -> Int32
    private typealias StateName = @convention(c) (CFDictionary, Int32) -> Unmanaged<CFString>?
    private typealias StateResidency = @convention(c) (CFDictionary, Int32) -> Int64

    private let createSamples: CreateSamples
    private let createDelta: CreateDelta
    private let channelName: GetString
    private let stateCount: StateCount
    private let stateName: StateName
    private let residency: StateResidency
    private let subscription: OpaquePointer
    private let channels: CFMutableDictionary
    /// "type/cluster/steps" → MHz of each step, slowest first.
    private let tables: [String: [Double]]
    private var previous: (sample: CFDictionary, time: Date)?

    init?() {
        guard let library = dlopen("/usr/lib/libIOReport.dylib", RTLD_NOW) else { return nil }
        func load<T>(_ name: String, as type: T.Type) -> T? {
            dlsym(library, name).map { unsafeBitCast($0, to: type) }
        }
        guard let copyChannels = load("IOReportCopyChannelsInGroup", as: CopyChannels.self),
              let createSubscription = load("IOReportCreateSubscription", as: CreateSubscription.self),
              let createSamples = load("IOReportCreateSamples", as: CreateSamples.self),
              let createDelta = load("IOReportCreateSamplesDelta", as: CreateDelta.self),
              let channelName = load("IOReportChannelGetChannelName", as: GetString.self),
              let stateCount = load("IOReportStateGetCount", as: StateCount.self),
              let stateName = load("IOReportStateGetNameForIndex", as: StateName.self),
              let residency = load("IOReportStateGetResidency", as: StateResidency.self),
              let channels = copyChannels("CPU Stats" as CFString, "CPU Core Performance States" as CFString, 0, 0, 0)?
                .takeRetainedValue()
        else { return nil }
        var subscribed: Unmanaged<CFMutableDictionary>?
        guard let subscription = createSubscription(nil, channels, &subscribed, 0, nil) else { return nil }
        subscribed?.release()

        self.createSamples = createSamples
        self.createDelta = createDelta
        self.channelName = channelName
        self.stateCount = stateCount
        self.stateName = stateName
        self.residency = residency
        self.subscription = subscription
        self.channels = channels
        self.tables = Self.frequencyTables()
    }

    /// Speeds over the time since the last call. The first call, or one after a gap of more
    /// than 5 seconds (the menu was closed), only starts a new window and returns nil.
    func sample() -> [Cluster]? {
        let now = Date()
        guard let current = createSamples(subscription, channels, nil)?.takeRetainedValue() else { return nil }
        defer { previous = (current, now) }
        guard let previous, now.timeIntervalSince(previous.time) <= 5,
              let delta = createDelta(previous.sample, current, nil)?.takeRetainedValue() else { return nil }

        // Add up each cluster's time at every working step (idle and powered-down states left out).
        var clusters: [String: (type: String, index: Int, residency: [Int64])] = [:]
        for item in ((delta as NSDictionary)["IOReportChannels"] as? [NSDictionary]) ?? [] {
            let channel = item as CFDictionary
            guard let name = channelName(channel)?.takeUnretainedValue() as String?,
                  let (type, index) = Self.cluster(of: name) else { continue }
            var working: [Int64] = []
            for step in 0..<stateCount(channel) {
                let state = stateName(channel, step)?.takeUnretainedValue() as String? ?? ""
                if state == "IDLE" || state == "DOWN" || state == "OFF" { continue }
                working.append(residency(channel, step))
            }
            let key = "\(type)\(index)"
            var entry = clusters[key] ?? (type, index, [Int64](repeating: 0, count: working.count))
            if entry.residency.count == working.count {
                for step in working.indices { entry.residency[step] += working[step] }
            }
            clusters[key] = entry
        }

        return clusters.values.sorted { ($0.type, $0.index) < ($1.type, $1.index) }.map { entry in
            let busy = entry.residency.reduce(0, +)
            var mhz: Double?
            if busy > 0, let table = tables["\(entry.type)/\(entry.index)/\(entry.residency.count)"] {
                mhz = zip(table, entry.residency).reduce(0) { $0 + $1.0 * Double($1.1) } / Double(busy)
            }
            return Cluster(type: entry.type, index: entry.index, mhz: mhz, busy: Double(busy))
        }
    }

    /// "PCPU3" → ("P", 0); "MCPU10" → ("M", 1): the type letter, then an optional cluster digit,
    /// then the core digit.
    private static func cluster(of channel: String) -> (String, Int)? {
        let characters = Array(channel)
        guard characters.count >= 5, characters[0].isUppercase, String(characters[1...3]) == "CPU" else { return nil }
        let digits = characters[4...].compactMap { $0.wholeNumberValue }
        guard digits.count == characters.count - 4 else { return nil }
        switch digits.count {
        case 1: return (String(characters[0]), 0)
        case 2: return (String(characters[0]), digits[0])
        default: return nil
        }
    }

    /// The speed-step tables from the device tree, keyed "type/cluster/steps".
    private static func frequencyTables() -> [String: [Double]] {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceNameMatching("pmgr"))
        guard service != 0 else { return [:] }
        defer { IOObjectRelease(service) }
        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let all = properties?.takeRetainedValue() as? [String: Any] else { return [:] }

        // Each table is a list of (frequency, voltage) pairs, 4 bytes each, little-endian;
        // the frequency is in Hz on M1–M3 and in kHz from M4 on.
        var tables: [String: [Double]] = [:]
        for (key, value) in all where key.hasPrefix("voltage-states") && key.hasSuffix("-sram") {
            guard let data = value as? Data, data.count >= 8 else { continue }
            let mhz: [Double] = stride(from: 0, through: data.count - 8, by: 8).compactMap { offset in
                let raw = Double(UInt32(littleEndian: data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: UInt32.self) }))
                return raw >= 1e8 ? raw / 1e6 : raw >= 1e5 ? raw / 1e3 : nil
            }
            if let lowest = mhz.min(), let highest = mhz.max(), lowest > 250, highest > 1000, highest < 6500 {
                tables[key] = mhz
            }
        }

        // Tables of the same length, in name order. P and E clusters have a known favourite;
        // otherwise clusters of one type take the tables of the right length in turn
        // (on M5 Pro the two "M" clusters get voltage-states22 and 23).
        func number(_ key: String) -> Int { Int(key.filter(\.isNumber)) ?? 0 }
        var byLength: [Int: [String]] = [:]
        for key in tables.keys.sorted(by: { number($0) < number($1) }) {
            byLength[tables[key]!.count, default: []].append(key)
        }
        let favourite = ["E": "voltage-states1-sram", "P": "voltage-states5-sram"]
        var result: [String: [Double]] = [:]
        for type in ["E", "M", "P"] {
            for (length, keys) in byLength {
                let pick = favourite[type].map { keys.contains($0) ? [$0] : keys } ?? keys
                for index in 0..<4 {
                    result["\(type)/\(index)/\(length)"] = tables[pick[index % pick.count]]
                }
            }
        }
        return result
    }
}
