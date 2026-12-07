import Foundation
import IOKit

/// What a MacBook's battery reports through `AppleSmartBattery`, read without admin rights
/// (checked on this M5 Pro, 2026-12-07).
struct BatteryReading {
    let level: Double            // 0...1 (CurrentCapacity, in percent)
    let charging: Bool           // IsCharging
    let onPower: Bool            // ExternalConnected: a charger is plugged in
    let full: Bool               // FullyCharged
    let minutesToFull: Int?      // AvgTimeToFull; nil while macOS is still working it out
    let minutesToEmpty: Int?     // AvgTimeToEmpty
    let cycles: Int?             // CycleCount
    let designCycles: Int?       // DesignCycleCount9C (1,000 on recent MacBooks)
    let maximumCapacity: Int?    // MaxCapacity: what the battery holds now, in percent of new
    let chargerWatts: Int?       // AdapterDetails › Watts
    let wattsIn: Double?         // PowerTelemetryData › SystemPowerIn: what comes from the charger
    let wattsUsed: Double?       // PowerTelemetryData › SystemLoad: what the whole Mac uses
    let batteryWatts: Double?    // Voltage × InstantAmperage: + into the battery, − out of it
}

enum BatterySensor {
    /// The battery's full report (a few dozen values, about a millisecond); nil on a Mac without one.
    static func read() -> BatteryReading? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let values = properties?.takeRetainedValue() as? [String: Any],
              (values["BatteryInstalled"] as? Bool) ?? true,
              let current = number(values["CurrentCapacity"]) else { return nil }

        let adapter = values["AdapterDetails"] as? [String: Any]
        let telemetry = values["PowerTelemetryData"] as? [String: Any]
        var batteryWatts: Double?
        if let millivolts = number(values["Voltage"]), let milliamps = number(values["InstantAmperage"] ?? values["Amperage"]) {
            batteryWatts = millivolts * milliamps / 1_000_000
        }
        return BatteryReading(
            level: min(1, max(0, current / 100)),
            charging: (values["IsCharging"] as? Bool) ?? false,
            onPower: (values["ExternalConnected"] as? Bool) ?? false,
            full: (values["FullyCharged"] as? Bool) ?? false,
            minutesToFull: minutes(values["AvgTimeToFull"]),
            minutesToEmpty: minutes(values["AvgTimeToEmpty"]),
            cycles: number(values["CycleCount"]).map { Int($0) },
            designCycles: number(values["DesignCycleCount9C"]).map { Int($0) },
            maximumCapacity: number(values["MaxCapacity"]).map { Int($0) },
            chargerWatts: number(adapter?["Watts"]).map { Int($0) },
            wattsIn: number(telemetry?["SystemPowerIn"]).map { $0 / 1000 },
            wattsUsed: number(telemetry?["SystemLoad"]).map { $0 / 1000 },
            batteryWatts: batteryWatts)
    }

    /// Only the charge, for the graph while the menu is closed (one value, a fraction of a millisecond).
    static func level() -> Double? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        let value = IORegistryEntryCreateCFProperty(service, "CurrentCapacity" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue()
        return number(value).map { min(1, max(0, $0 / 100)) }
    }

    /// A number from the registry. Negative amounts (a battery giving power) arrive as huge
    /// unsigned values; read as a signed 64-bit number they come out right.
    private static func number(_ value: Any?) -> Double? {
        guard let number = value as? NSNumber else { return nil }
        return Double(number.int64Value)
    }

    /// Minutes, where 65535 means "not known yet" and 0 "nothing to say".
    private static func minutes(_ value: Any?) -> Int? {
        guard let minutes = number(value).map({ Int($0) }), minutes > 0, minutes < 65535 else { return nil }
        return minutes
    }
}
