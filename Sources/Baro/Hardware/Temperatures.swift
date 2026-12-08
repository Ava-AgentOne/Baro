import Foundation

/// What a temperature sensor measures.
enum ThermalPart: String, CaseIterable {
    case cpu = "CPU"
    case gpu = "GPU"
    case ssd = "SSD"
    case battery = "Battery"
}

struct TemperatureReading {
    let average: Double
    let hottest: Double
    let sensors: Int
    /// The CPU only, where its sensors are tied to its core groups (`Temperatures.cpuLines` > 1):
    /// each group's average, in the profile's group order (nil: none of that group's sensors
    /// answered). Empty elsewhere.
    var groups: [Double?] = []
}

/// Temperatures from the SMC, grouped by what they measure.
///
/// The only per-chip knowledge in Baro lives in `part(for:)` and `init`: which key prefix means
/// what. Apple doesn't document the keys; on Apple silicon `Tp` = CPU (confirmed on M5 Pro by
/// loading the cores, 2026-11-10), `Te` = CPU efficiency cores on older chips, `Tg` = GPU,
/// `TH` = SSD, `TB` = battery. A new chip with renamed keys shows no temperature (never a
/// wrong one) until a line is added here.
final class Temperatures {
    private let smc = SMC()
    private var keysByPart: [ThermalPart: [String]] = [:]
    private let cacheKey: String
    private var latest: [String: (value: Double, time: Date)] = [:]
    private var cursor: [ThermalPart: Int] = [:]
    private var lastMenuRead: [ThermalPart: Date] = [:]
    /// CPU key prefix → core group, where proven. On M5 Pro (2026-12-08, loading each core group in
    /// turn) the 23 `Tp` sensors follow the Super cores (cluster type P) and the 40 `Tm` sensors the
    /// Performance cores (type M): +13 °C in 3 s on `Tp` with only the Super cores busy, while `Tm`
    /// rose 2. Elsewhere the letters aren't proven to match the groups (other monitoring apps' sensor
    /// lists put M1's efficiency cores under `Tp` too), so there the CPU stays one line.
    private let groupOfPrefix: [String: Int]
    private let coreGroups: Int
    /// The CPU graph's line count, known once the sensors are found (`cpuLines`).
    private var cpuSplit = false
    private(set) var isDiscovered = false

    init(profile: HardwareProfile) {
        // Bump the version if the discovery rules change, so every Mac looks again. v2 (2026-12-08):
        // `Tm` counts as the CPU on Macs with Performance (M) clusters; v1's list is removed.
        cacheKey = "temperatureKeys.v2.\(profile.modelIdentifier)"
        UserDefaults.standard.removeObject(forKey: "temperatureKeys.v1.\(profile.modelIdentifier)")
        coreGroups = profile.coreGroups.count
        if let superCores = profile.groupOfClusterType["P"], let performanceCores = profile.groupOfClusterType["M"] {
            groupOfPrefix = ["Tp": superCores, "Tm": performanceCores]
        } else {
            groupOfPrefix = [:]
        }
    }

    var isAvailable: Bool { smc.isOpen }

    /// Finds the working sensors. The first launch on a Mac walks every SMC key (a second
    /// or so), off the main thread; the list is then remembered per Mac model.
    func discover(done: (() -> Void)? = nil) {
        if let saved = UserDefaults.standard.stringArray(forKey: cacheKey), !saved.isEmpty {
            found(saved)
            done?()
            return
        }
        let cacheKey = self.cacheKey, withM = !groupOfPrefix.isEmpty
        DispatchQueue.global(qos: .utility).async {
            let keys = Self.findKeys(SMC(), withM: withM)
            DispatchQueue.main.async {
                if !keys.isEmpty { UserDefaults.standard.set(keys, forKey: cacheKey) }
                self.found(keys)
                done?()
            }
        }
    }

    /// The same walk, right now (for `--selftest`).
    func discoverNow() {
        found(Self.findKeys(smc, withM: !groupOfPrefix.isEmpty))
    }

    private func found(_ keys: [String]) {
        keysByPart = Self.grouped(keys, withM: !groupOfPrefix.isEmpty)
        let groupsWithSensors = Set((keysByPart[.cpu] ?? []).compactMap { groupOfPrefix[String($0.prefix(2))] })
        cpuSplit = !groupOfPrefix.isEmpty && groupsWithSensors.count == coreGroups
        isDiscovered = true
    }

    func sensorCount(_ part: ThermalPart) -> Int {
        keysByPart[part]?.count ?? 0
    }

    /// How many lines the CPU's temperature graph has: one per core group where the sensors are
    /// tied to the groups and every group has some, else one for the whole CPU. Nil until the
    /// sensors are found.
    var cpuLines: Int? {
        isDiscovered ? (cpuSplit ? coreGroups : 1) : nil
    }

    /// One part's temperature, for the open menu. Each sensor read takes about 0.2 ms (0.02 ms of
    /// it Baro's own processor time, 2026-12-08) and an M5 Pro GPU has 42, so each call refreshes a
    /// rotating batch of `batch` sensors and reports over the latest value of every sensor. The
    /// first call, and the first after a pause of more than 15 s (the menu was closed), reads them
    /// all, so values from the last time the menu was open never mix with fresh ones; a value older
    /// than a minute (a sensor that stopped answering) is left out instead of counting forever
    /// (both 2026-12-05).
    func read(_ part: ThermalPart, batch: Int = 8) -> TemperatureReading? {
        let keys = keysByPart[part] ?? []
        guard !keys.isEmpty else { return nil }
        let now = Date()
        let paused = lastMenuRead[part].map { now.timeIntervalSince($0) > 15 } ?? true
        lastMenuRead[part] = now
        let toRead: [String]
        if keys.count <= batch || paused {
            toRead = keys
        } else {
            let start = (cursor[part] ?? 0) % keys.count
            toRead = (0..<batch).map { keys[(start + $0) % keys.count] }
            cursor[part] = (start + batch) % keys.count
        }
        refresh(toRead, at: now)
        return reading(part, over: keys, at: now)
    }

    /// One part's temperature for the graphs while the menu is closed (2026-12-08), read right now
    /// and reported over what was read, so the graph follows at once. The CPU reads every sensor
    /// (63 on M5 Pro, about 1.3 ms of processor time): under load six or a dozen of them strayed up
    /// to 2° from the full average, since some sit by the busy cores. The GPU's sensors agreed
    /// within 0.2° in the same test, so six of them, spread over the list, are enough.
    func readForGraph(_ part: ThermalPart) -> TemperatureReading? {
        let keys = keysByPart[part] ?? []
        guard !keys.isEmpty else { return nil }
        let chosen = part == .gpu ? Self.spread(keys, 6) : keys
        let now = Date()
        refresh(chosen, at: now)
        return reading(part, over: chosen, at: now)
    }

    /// A part's temperature from the values its own row already read, reading nothing (nil when
    /// none is fresher than a minute). For the Fans panel (2026-12-08), so no module reads another's.
    func current(_ part: ThermalPart) -> TemperatureReading? {
        let keys = keysByPart[part] ?? []
        guard !keys.isEmpty else { return nil }
        return reading(part, over: keys, at: Date())
    }

    private func refresh(_ keys: [String], at time: Date) {
        for key in keys {
            if let value = smc.read(key), Self.plausible(value) { latest[key] = (value, time) }
        }
    }

    private func reading(_ part: ThermalPart, over keys: [String], at now: Date) -> TemperatureReading? {
        func fresh(_ key: String) -> Double? {
            latest[key].flatMap { now.timeIntervalSince($0.time) <= 60 ? $0.value : nil }
        }
        let values = keys.compactMap(fresh)
        guard let hottest = values.max() else { return nil }
        var result = TemperatureReading(average: values.reduce(0, +) / Double(values.count), hottest: hottest,
                                        sensors: values.count)
        if part == .cpu, cpuSplit {
            result.groups = (0..<coreGroups).map { group in
                let own = keys.filter { groupOfPrefix[String($0.prefix(2))] == group }.compactMap(fresh)
                return own.isEmpty ? nil : own.reduce(0, +) / Double(own.count)
            }
        }
        return result
    }

    /// At most `count` keys spread evenly over the list, the same ones every time.
    private static func spread(_ keys: [String], _ count: Int) -> [String] {
        guard keys.count > count else { return keys }
        return (0..<count).map { keys[$0 * keys.count / count] }
    }

    private static func findKeys(_ smc: SMC, withM: Bool) -> [String] {
        guard smc.isOpen else { return [] }
        return smc.allKeys().filter { key in
            guard key.hasPrefix("T"), part(for: key, withM: withM) != nil,
                  let info = smc.info(key), info.type == "flt " || info.type == "sp78",
                  let value = smc.read(key) else { return false }
            return plausible(value)
        }
    }

    private static func grouped(_ keys: [String], withM: Bool) -> [ThermalPart: [String]] {
        var result: [ThermalPart: [String]] = [:]
        for key in keys {
            if let part = part(for: key, withM: withM) { result[part, default: []].append(key) }
        }
        return result
    }

    /// `Tm` is the CPU only on a Mac with Performance (M) clusters (M5 Pro, 2026-12-08); elsewhere
    /// its meaning is unknown, so it is left out.
    private static func part(for key: String, withM: Bool) -> ThermalPart? {
        switch key.prefix(2) {
        case "Tp", "Te": return .cpu
        case "Tm": return withM ? .cpu : nil
        case "Tg": return .gpu
        case "TH": return .ssd
        case "TB": return .battery
        default: return nil
        }
    }

    private static func plausible(_ value: Double) -> Bool {
        value > 5 && value < 130
    }
}

/// The colour step of a temperature dot: blue below 80°C, amber from 80, red from 95. Raised on
/// request (2026-12-05) from 60/80, which kept the dots amber on an M5 Pro that sits at 60–68°C
/// in normal use; Apple chips run warm, so amber now means really hot.
enum Heat {
    static let warm = 80.0, hot = 95.0

    static func step(_ celsius: Double?) -> Int {
        guard let celsius else { return 0 }
        return celsius >= hot ? 2 : celsius >= warm ? 1 : 0
    }
}
