import AppKit

final class MemoryModule: TelemetryModule {
    let id = "memory"
    let title = "RAM"
    let rowIcon: RowIcon? = .symbol("memorychip")
    let isAvailable = true
    let menuInterval: TimeInterval = 1
    /// Memory is read every 5 seconds even with the menu closed, for the graph (2026-12-07; until
    /// then pressure every 15 s for a 10-minute line). One read costs well under a millisecond.
    let backgroundInterval: TimeInterval? = 5

    let total: UInt64
    private(set) var snapshot: MemorySnapshot?
    /// Memory used, as a share of all memory, for the panel's graph: up to a day, saved.
    var graph = HistoryStore.shared.series("memory", channels: 1)
    let processes = ProcessList()
    /// Called on the main thread when a new app list arrives (the open panel redraws).
    var onAppsUpdated: (() -> Void)?

    init(profile: HardwareProfile) {
        total = profile.memoryBytes
    }

    func sample(_ level: SampleLevel) {
        snapshot = HostMemory.read(total: total) ?? snapshot
        if let snapshot, snapshot.total > 0 { graph.add([Double(snapshot.used) / Double(snapshot.total)]) }
        guard level >= .menu else { return }
        if level == .panel {
            processes.refresh { [weak self] in self?.onAppsUpdated?() }
        }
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
    /// `--render` only: made-up use in place of this Mac's.
    func showSampleGraph(_ graph: GraphSeries) {
        self.graph = graph
    }
}
