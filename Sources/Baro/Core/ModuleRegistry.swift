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
            FansModule(temperatures: temperatures),   // above Battery, as he asked (2026-12-08)
            BatteryModule(temperatures: temperatures),
            DevicesModule(),   // other devices' batteries, under Battery (2026-12-10)
        ]
        return all.filter { $0.isAvailable }
    }
}
