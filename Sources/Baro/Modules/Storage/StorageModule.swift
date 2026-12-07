import AppKit

final class StorageModule: TelemetryModule {
    let id = "storage"
    let title = "SSD"
    let rowIcon: RowIcon? = .symbol("internaldrive")
    let isAvailable = true
    /// Read and write speed live while the menu is open. Free space and the SSD temperature
    /// change slowly, so those are read only every 15 seconds.
    let menuInterval: TimeInterval = 1
    /// With the menu closed, the read/write counters every 4 s keep the 2-minute history.
    let backgroundInterval: TimeInterval? = 4

    private let temperatures: Temperatures?
    private(set) var snapshot: DiskSnapshot?
    private(set) var temperature: TemperatureReading?
    /// The SSD's own health report; read when the SSD panel opens, then once a minute.
    private(set) var health: SSDHealthReport?
    private var lastHealthRead: Date?
    /// Bytes per second right now.
    private(set) var readRate = 0.0
    private(set) var writeRate = 0.0
    /// One point every 4 seconds over the last 2 minutes.
    private(set) var readHistory = History(capacity: 30)
    private(set) var writeHistory = History(capacity: 30)
    /// The apps using the disk most; refreshed only while the SSD panel is open.
    let processes = ProcessList()
    var onAppsUpdated: (() -> Void)?

    private var lastSpaceRead = Date.distantPast
    private var lastCounters: (counters: DiskActivity.Counters, time: Date)?
    private var historyStart: (counters: DiskActivity.Counters, time: Date)?

    init(temperatures: Temperatures?) {
        self.temperatures = temperatures
        snapshot = DiskSpace.read()
        lastSpaceRead = Date()
    }

    func sample(_ level: SampleLevel) {
        let now = Date()
        if let counters = DiskActivity.counters() {
            if let last = lastCounters {
                let elapsed = now.timeIntervalSince(last.time)
                if elapsed > 0.2 {
                    let change = DiskActivity.change(from: last.counters, to: counters)
                    readRate = Double(change.read) / elapsed
                    writeRate = Double(change.written) / elapsed
                }
            }
            lastCounters = (counters, now)
            if let start = historyStart {
                let elapsed = now.timeIntervalSince(start.time)
                if elapsed >= 3.9 {
                    let change = DiskActivity.change(from: start.counters, to: counters)
                    readHistory.append(Double(change.read) / elapsed)
                    writeHistory.append(Double(change.written) / elapsed)
                    historyStart = (counters, now)
                }
            } else {
                historyStart = (counters, now)
            }
        }
        guard level >= .menu else { return }
        if now.timeIntervalSince(lastSpaceRead) >= 15 || temperature == nil {
            snapshot = DiskSpace.read() ?? snapshot
            temperature = temperatures?.read(.ssd)
            lastSpaceRead = now
        }
        if level == .panel {
            processes.refresh { [weak self] in self?.onAppsUpdated?() }
            if lastHealthRead.map({ now.timeIntervalSince($0) >= 60 }) ?? true {
                health = SSDHealth.read() ?? health
                lastHealthRead = now
            }
        }
    }

    /// The apps reading and writing the most right now (helpers included).
    var busiestApps: [AppUsage] {
        Array(processes.apps.filter { $0.diskRead + $0.diskWrite >= 1000 }
            .sorted { $0.diskRead + $0.diskWrite > $1.diskRead + $1.diskWrite }.prefix(5))
    }

    var row: RowSummary {
        guard let disk = snapshot, disk.total > 0 else {
            return RowSummary(value: "–", detail: "Reading…", fraction: 0)
        }
        let used = Double(disk.used) / Double(disk.total)
        var detail = "\(Format.diskSize(disk.free)) free of \(Format.diskSize(disk.total))"
        if let temperature { detail += " · \(Format.celsius(temperature.average))" }
        return RowSummary(value: Format.percent(used), detail: detail, fraction: used)
    }

    func makePanelView() -> NSView? {
        SSDPanelView(module: self)
    }
}

extension StorageModule {
    /// `--render` only: made-up reading and writing before the live readings (see
    /// CPUModule.showSampleHistory).
    func showSampleHistory(read: [Double], write: [Double], endingAt end: Date = Date()) {
        var time = end.addingTimeInterval(-4 * Double(read.count))
        for (read, write) in zip(read, write) {
            readHistory.append(read, at: time)
            writeHistory.append(write, at: time)
            time += 4
        }
    }
}
