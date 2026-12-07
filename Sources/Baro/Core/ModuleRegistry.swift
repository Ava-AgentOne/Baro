/// The rows of the menu, top to bottom.
/// A new reading = a new module type plus one line here; nothing else changes.
enum ModuleRegistry {
    static func makeModules(profile: HardwareProfile, temperatures: Temperatures?) -> [TelemetryModule] {
        let all: [TelemetryModule] = [
            CPUModule(profile: profile, temperatures: temperatures),
            MemoryModule(profile: profile),
            StorageModule(temperatures: temperatures),
            GPUModule(profile: profile, temperatures: temperatures),
            NetworkModule(),
            BatteryModule(temperatures: temperatures),
        ]
        return all.filter { $0.isAvailable }
    }
}
