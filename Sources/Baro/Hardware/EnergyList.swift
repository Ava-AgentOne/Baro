import Darwin
import Foundation

/// The apps using the most energy right now, for the Battery panel: each process's own count of
/// the energy its processor work cost (`proc_pid_rusage`, `ri_energy_nj`), as milliwatts between
/// two looks, helpers added to their app. Processes owned by the system (root) can't be read and
/// are left out. Read off the main thread, every 3 s while the panel is open (a few milliseconds).
final class EnergyList {
    private(set) var apps: [AppUsage] = []
    private(set) var lastUpdate: Date?
    private var running = false
    // Touched only by the background refresh (one at a time).
    private var identities: [Int32: (name: String, bundle: String?)] = [:]
    private var previous: [Int32: UInt64] = [:]
    private var previousTime: Date?

    /// Starts a refresh unless one is running or the last one is under `minimumAge` old.
    /// `done` runs on the main thread.
    func refresh(minimumAge: TimeInterval = 2.5, done: @escaping () -> Void) {
        if running { return }
        if let lastUpdate, Date().timeIntervalSince(lastUpdate) < minimumAge { return }
        running = true
        DispatchQueue.global(qos: .utility).async {
            let result = self.collect()
            DispatchQueue.main.async {
                self.apps = result
                self.lastUpdate = Date()
                self.running = false
                done()
            }
        }
    }

    /// The same work, right now (for `--selftest`).
    func refreshNow() {
        apps = collect()
        lastUpdate = Date()
    }

    /// Made-up apps for the `--render` pictures, which are published.
    func showSample(_ sample: [AppUsage]) {
        apps = sample
        lastUpdate = Date()
    }

    /// The five apps using the most energy (at least 1 mW).
    var busiestApps: [AppUsage] {
        Array(apps.filter { $0.energy >= 1 }.sorted { $0.energy > $1.energy }.prefix(5))
    }

    private func collect() -> [AppUsage] {
        let now = Date()
        let elapsed = previousTime.map { now.timeIntervalSince($0) }
        var totals: [Int32: UInt64] = [:]
        var known: [Int32: (name: String, bundle: String?)] = [:]
        var byName: [String: AppUsage] = [:]

        for pid in Self.allProcesses() where pid > 0 {
            guard let energy = Self.energy(of: pid) else { continue }   // root-owned: can't be read
            totals[pid] = energy
            guard let elapsed, elapsed > 0, let before = previous[pid], energy >= before else { continue }
            let milliwatts = Double(energy - before) / elapsed / 1_000_000
            guard milliwatts > 0 else { continue }
            let identity = identities[pid] ?? ProcessList.identify(pid: pid, command: Self.name(of: pid))
            known[pid] = identity
            var app = byName[identity.name]
                ?? AppUsage(name: identity.name, bundlePath: identity.bundle, memory: 0, cpu: 0, diskRead: 0, diskWrite: 0)
            app.energy += milliwatts
            byName[identity.name] = app
        }
        identities.merge(known) { $1 }
        identities = identities.filter { totals[$0.key] != nil }
        previous = totals
        previousTime = now
        return Array(byName.values)
    }

    private static func allProcesses() -> [Int32] {
        let bytes = proc_listpids(UInt32(PROC_ALL_PIDS), 0, nil, 0)
        guard bytes > 0 else { return [] }
        var pids = [Int32](repeating: 0, count: Int(bytes) / MemoryLayout<Int32>.size + 64)
        let filled = proc_listpids(UInt32(PROC_ALL_PIDS), 0, &pids, Int32(pids.count * MemoryLayout<Int32>.size))
        guard filled > 0 else { return [] }
        return Array(pids.prefix(Int(filled) / MemoryLayout<Int32>.size))
    }

    /// Nanojoules of processor work since the process started (Apple Silicon keeps this count).
    private static func energy(of pid: Int32) -> UInt64? {
        var info = rusage_info_v6()
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(pid, RUSAGE_INFO_V6, $0)
            }
        }
        return result == 0 ? info.ri_energy_nj : nil
    }

    private static func name(of pid: Int32) -> String {
        var buffer = [CChar](repeating: 0, count: Int(MAXCOMLEN) + 1)
        proc_name(pid, &buffer, UInt32(buffer.count))
        return String(cString: buffer)
    }
}
