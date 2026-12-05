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
}

/// Temperatures from the SMC, grouped by what they measure.
///
/// The only per-chip knowledge in Baro lives in `part(for:)`: which key prefix means
/// what. Apple doesn't document the keys; on Apple silicon `Tp` = CPU (confirmed on M5 Pro
/// by loading the cores, 2026-11-10), `Te` = CPU efficiency cores on older chips, `Tg` = GPU,
/// `TH` = SSD, `TB` = battery. A new chip with renamed keys shows no temperature (never a
/// wrong one) until a line is added here.
final class Temperatures {
    private let smc = SMC()
    private var keysByPart: [ThermalPart: [String]] = [:]
    private let cacheKey: String
    private var latest: [String: (value: Double, time: Date)] = [:]
    private var cursor: [ThermalPart: Int] = [:]
    private var lastRead: [ThermalPart: Date] = [:]

    init(modelIdentifier: String) {
        // Bump "v1" if the discovery rules change, so every Mac looks again.
        cacheKey = "temperatureKeys.v1.\(modelIdentifier)"
    }

    var isAvailable: Bool { smc.isOpen }

    /// Finds the working sensors. The first launch on a Mac walks every SMC key (a second
    /// or so), off the main thread; the list is then remembered per Mac model.
    func discover(done: (() -> Void)? = nil) {
        if let saved = UserDefaults.standard.stringArray(forKey: cacheKey), !saved.isEmpty {
            keysByPart = Self.grouped(saved)
            done?()
            return
        }
        let cacheKey = self.cacheKey
        DispatchQueue.global(qos: .utility).async {
            let keys = Self.findKeys(SMC())
            DispatchQueue.main.async {
                if !keys.isEmpty { UserDefaults.standard.set(keys, forKey: cacheKey) }
                self.keysByPart = Self.grouped(keys)
                done?()
            }
        }
    }

    /// The same walk, right now (for `--selftest`).
    func discoverNow() {
        keysByPart = Self.grouped(Self.findKeys(smc))
    }

    func sensorCount(_ part: ThermalPart) -> Int {
        keysByPart[part]?.count ?? 0
    }

    /// One part's temperature. Each sensor read costs about 0.2 ms and an M5 Pro GPU has 42,
    /// so each call refreshes a rotating batch of `batch` sensors and reports over the latest
    /// value of every sensor. The first call, and the first after a pause of more than 15 s
    /// (the menu was closed), reads them all, so values from the last time the menu was open
    /// never mix with fresh ones; a value older than a minute (a sensor that stopped
    /// answering) is left out instead of counting forever (both 2026-12-05).
    func read(_ part: ThermalPart, batch: Int = 8) -> TemperatureReading? {
        let keys = keysByPart[part] ?? []
        guard !keys.isEmpty else { return nil }
        let now = Date()
        let paused = lastRead[part].map { now.timeIntervalSince($0) > 15 } ?? true
        lastRead[part] = now
        let toRead: [String]
        if keys.count <= batch || paused {
            toRead = keys
        } else {
            let start = (cursor[part] ?? 0) % keys.count
            toRead = (0..<batch).map { keys[(start + $0) % keys.count] }
            cursor[part] = (start + batch) % keys.count
        }
        for key in toRead {
            if let value = smc.read(key), Self.plausible(value) { latest[key] = (value, now) }
        }
        let values = keys.compactMap { key in
            latest[key].flatMap { now.timeIntervalSince($0.time) <= 60 ? $0.value : nil }
        }
        guard let hottest = values.max() else { return nil }
        return TemperatureReading(average: values.reduce(0, +) / Double(values.count), hottest: hottest, sensors: values.count)
    }

    private static func findKeys(_ smc: SMC) -> [String] {
        guard smc.isOpen else { return [] }
        return smc.allKeys().filter { key in
            guard key.hasPrefix("T"), part(for: key) != nil,
                  let info = smc.info(key), info.type == "flt " || info.type == "sp78",
                  let value = smc.read(key) else { return false }
            return plausible(value)
        }
    }

    private static func grouped(_ keys: [String]) -> [ThermalPart: [String]] {
        var result: [ThermalPart: [String]] = [:]
        for key in keys {
            if let part = part(for: key) { result[part, default: []].append(key) }
        }
        return result
    }

    private static func part(for key: String) -> ThermalPart? {
        switch key.prefix(2) {
        case "Tp", "Te": return .cpu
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
    static func step(_ celsius: Double?) -> Int {
        guard let celsius else { return 0 }
        return celsius >= 95 ? 2 : celsius >= 80 ? 1 : 0
    }
}
