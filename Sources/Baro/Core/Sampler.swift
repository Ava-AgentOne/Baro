import Foundation

/// One shared clock for every reading.
///
/// Menu closed: the icon's modules at the chosen update speed, plus light background reads
/// (RAM pressure every 15 s for its history). Menu opens: everything is read at once, then
/// each module at its own interval. A module whose side panel is open is read at `.panel`
/// level. Between readings the clock sleeps until the next one is due.
final class Sampler {
    private let modules: [TelemetryModule]
    private var iconModuleIDs: Set<String>
    private var lastRead: [String: Date] = [:]
    private var timer: Timer?
    private var panelModuleID: String?
    /// The modules the game overlay shows while it is up (2026-12-11): read at the menu's level,
    /// at the overlay's own speed.
    private var overlayModuleIDs: Set<String> = []
    private var overlayInterval: TimeInterval = 1
    private(set) var level: SampleLevel = .icon
    var onTick: (() -> Void)?

    init(modules: [TelemetryModule], iconModules: [TelemetryModule]) {
        self.modules = modules
        self.iconModuleIDs = Set(iconModules.map { $0.id })
    }

    /// The modules the menu bar shows (the CPU, plus the network when its speeds are switched on).
    func setIconModules(_ iconModules: [TelemetryModule]) {
        let ids = Set(iconModules.map { $0.id })
        guard ids != iconModuleIDs else { return }
        iconModuleIDs = ids
        reschedule()
    }

    func start() {
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick(force: false)
        }
        timer.tolerance = 0.1
        // .common keeps the clock running while the menu is open (menus track in their own mode).
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        tick(force: true)
    }

    func setLevel(_ newLevel: SampleLevel) {
        let rising = newLevel > level
        level = newLevel
        if newLevel < .menu { panelModuleID = nil }
        if rising { tick(force: true) }
    }

    /// The module whose side panel just opened (nil when it closed).
    func setPanel(_ moduleID: String?) {
        panelModuleID = moduleID
        if moduleID != nil { tick(force: true) }
    }

    /// The game overlay came up, went away, or changed what it shows or how often.
    func setOverlay(_ modules: [TelemetryModule], interval: TimeInterval) {
        let ids = Set(modules.map(\.id))
        guard ids != overlayModuleIDs || interval != overlayInterval else { return }
        overlayModuleIDs = ids
        overlayInterval = interval
        reschedule()
    }

    /// Seconds between reads of a module right now; nil: not read at all.
    private func interval(for module: TelemetryModule) -> TimeInterval? {
        let usual = usualInterval(for: module)
        guard overlayModuleIDs.contains(module.id) else { return usual }
        return min(usual ?? .infinity, overlayInterval)
    }

    private func usualInterval(for module: TelemetryModule) -> TimeInterval? {
        if iconModuleIDs.contains(module.id) {
            // A steady rhythm (CPU use is a difference between two reads): every second
            // while the menu is open, at the chosen update speed (1, 2 or 5 s) while closed, but
            // never less often than the module's own background reads (the network's counters
            // must be read often enough not to wrap).
            if level >= .menu { return 1 }
            return min(Settings.refreshInterval, module.backgroundInterval ?? .infinity)
        }
        return level >= .menu ? module.menuInterval : module.backgroundInterval
    }

    private func tick(force: Bool) {
        let now = Date()
        for module in modules {
            guard let interval = interval(for: module) else { continue }
            let since = lastRead[module.id].map { now.timeIntervalSince($0) } ?? .infinity
            // A forced tick (menu or panel opening) reads the menu's modules at once, but never
            // the icon's ahead of its rhythm.
            let forced = force && level >= .menu && !iconModuleIDs.contains(module.id)
            guard forced || since >= interval - 0.1 else { continue }
            var moduleLevel: SampleLevel = level >= .menu && module.id == panelModuleID ? .panel : level
            if overlayModuleIDs.contains(module.id) { moduleLevel = max(moduleLevel, .menu) }
            module.sample(moduleLevel)
            lastRead[module.id] = now
        }
        onTick?()
        scheduleNext(after: now)
    }

    /// After a change of update speed: the next wake-up moves to the new rhythm at once.
    func reschedule() {
        scheduleNext(after: Date())
    }

    /// Sleeps until the next reading is due instead of waking every second (2026-12-05): with
    /// the menu closed and updates every 2 or 5 seconds, Baro now wakes only when something is
    /// read. A wake-up time set while the timer fires is kept by the run loop when it is later
    /// than the one just used, which it always is here; the 1-second repeat stays as a fallback.
    private func scheduleNext(after now: Date) {
        guard let timer else { return }
        var next = now.addingTimeInterval(60)
        for module in modules {
            guard let interval = interval(for: module) else { continue }
            let due = (lastRead[module.id] ?? now).addingTimeInterval(interval)
            if due < next { next = due }
        }
        timer.fireDate = max(next, now.addingTimeInterval(0.25))
    }
}
