import AppKit

final class MemoryModule: TelemetryModule {
    let id = "memory"
    let title = "RAM"
    let rowIcon: RowIcon? = .symbol("memorychip")
    let isAvailable = true
    let menuInterval: TimeInterval = 1
    /// Pressure is read every 15 seconds even with the menu closed, for the 10-minute line.
    let backgroundInterval: TimeInterval? = 15

    let total: UInt64
    private(set) var snapshot: MemorySnapshot?
    /// Memory pressure every 15 seconds over the last 10 minutes, oldest first.
    private(set) var pressureHistory = History(capacity: 40)
    let processes = ProcessList()
    /// Called on the main thread when a new app list arrives (the open panel redraws).
    var onAppsUpdated: (() -> Void)?

    private var lastHistoryPoint: Date?

    init(profile: HardwareProfile) {
        total = profile.memoryBytes
    }

    func sample(_ level: SampleLevel) {
        if level == .icon {
            if let pressure = HostMemory.pressure() { addHistoryPoint(pressure) }
            return
        }
        snapshot = HostMemory.read(total: total) ?? snapshot
        if let snapshot { addHistoryPoint(snapshot.pressure) }
        if level == .panel {
            processes.refresh { [weak self] in self?.onAppsUpdated?() }
        }
    }

    private func addHistoryPoint(_ pressure: Double) {
        let now = Date()
        if let last = lastHistoryPoint, now.timeIntervalSince(last) < 14.5 { return }
        pressureHistory.append(pressure)
        lastHistoryPoint = now
    }

    /// The apps using the most memory, helpers included.
    var busiestApps: [AppUsage] {
        Array(processes.apps.sorted { $0.memory > $1.memory }.prefix(6))
    }

    var row: RowSummary {
        guard let memory = snapshot, memory.total > 0 else {
            return RowSummary(value: "–", detail: "Reading…", fraction: 0)
        }
        let used = Double(memory.used) / Double(memory.total)
        // macOS fills spare memory on purpose, so the bar's colour follows pressure, not use.
        return RowSummary(
            value: Format.percent(used),
            detail: "\(Format.gigabytes(memory.used)) of \(Format.memorySize(memory.total)) · pressure \(Format.percent(memory.pressure))",
            fraction: used,
            alert: memory.pressure
        )
    }

    func makePanelView() -> NSView? {
        RAMPanelView(module: self)
    }
}

extension MemoryModule {
    /// `--render` only: made-up pressure before the live reading (see CPUModule.showSampleHistory).
    func showSampleHistory(_ pressure: [Double], endingAt end: Date = Date()) {
        var time = end.addingTimeInterval(-15 * Double(pressure.count))
        for value in pressure {
            pressureHistory.append(value, at: time)
            time += 15
        }
    }
}
