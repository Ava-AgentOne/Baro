import AppKit

final class GPUModule: TelemetryModule {
    let id = "gpu"
    let title = "GPU"
    let rowIcon: RowIcon? = .drawn(.graphicsCard)   // Apple has none; picked from Design/gpu-icon (B)
    let isAvailable = true
    let menuInterval: TimeInterval = 1
    /// With the menu closed, a reading every 4 s keeps the 2-minute history.
    let backgroundInterval: TimeInterval? = 4

    private let stats = GPUStats()
    private let temperatures: Temperatures?
    let chip: String
    let cores: Int?
    private(set) var utilization = 0.0
    private(set) var memoryInUse: UInt64 = 0
    private(set) var memorySetAside: UInt64 = 0
    private(set) var temperature: TemperatureReading?
    /// One point every 4 seconds (the average of the readings in between) over 2 minutes.
    private(set) var history = History(capacity: 30)
    /// Use for the panel's graph, up to a day, saved across restarts.
    var graph = HistoryStore.shared.series("gpu", channels: 1)
    /// The temperature for the panel's second graph, the same way (2026-12-08).
    var heatGraph = HistoryStore.shared.series("gpu-temperature", channels: 1)

    private var zeroStreak = 0
    private var lastTemperatureRead: Date?
    private var windowSum = 0.0, windowCount = 0
    private var windowStart = Date()

    init(profile: HardwareProfile, temperatures: Temperatures?) {
        chip = profile.chip
        cores = profile.gpuCores
        self.temperatures = temperatures
    }

    func sample(_ level: SampleLevel) {
        // Temperature: every 2 s while the menu is open; every 4 s while it is closed (since
        // 2026-12-08, for the graph), then six of its sensors (`readForGraph`).
        let sinceTemperature = lastTemperatureRead.map { Date().timeIntervalSince($0) } ?? .infinity
        if sinceTemperature >= (level >= .menu ? 1.9 : 3.9) {
            temperature = level >= .menu ? temperatures?.read(.gpu) : temperatures?.readForGraph(.gpu)
            if let temperature { heatGraph.add([temperature.average]) }
            lastTemperatureRead = Date()
        }
        guard let reading = stats.read() else { return }
        memoryInUse = reading.memoryInUse
        memorySetAside = reading.memorySetAside
        // On M5 the driver sometimes reports 0 for a single reading in the middle of steady work
        // (found by Mac Status, 2026-11-10): hold one 0, believe two in a row.
        var held = false
        if reading.utilization == 0 {
            zeroStreak += 1
            held = zeroStreak == 1 && utilization > 0
        } else {
            zeroStreak = 0
        }
        if !held { utilization = reading.utilization }
        graph.add([utilization])

        windowSum += utilization
        windowCount += 1
        if Date().timeIntervalSince(windowStart) >= 3.9 {
            history.append(windowSum / Double(windowCount))
            windowSum = 0
            windowCount = 0
            windowStart = Date()
        }
    }

    /// Average use over the history (up to 2 minutes).
    var recentAverage: Double? {
        history.values.isEmpty ? nil : history.values.reduce(0, +) / Double(history.values.count)
    }

    /// Whether this Mac's GPU has temperature sensors Baro knows (nil: still looking).
    var hasTemperature: Bool? {
        guard let temperatures, temperatures.isDiscovered else { return temperatures == nil ? false : nil }
        return temperatures.sensorCount(.gpu) > 0
    }

    var row: RowSummary {
        var parts: [String] = []
        if let temperature { parts.append(Format.celsius(temperature.average)) }
        parts.append("\(Format.memory(memoryInUse)) in use")
        return RowSummary(
            value: Format.percent(utilization),
            detail: parts.joined(separator: " · "),
            fraction: utilization
        )
    }

    func makePanelView() -> NSView? {
        GPUPanelView(module: self)
    }
}

extension GPUModule {
    /// `--render` only: a made-up temperature now, to fit the made-up graph.
    func showSampleTemperature(_ reading: TemperatureReading) {
        temperature = reading
    }

    /// `--render` only: made-up use before the live readings (see CPUModule.showSampleHistory).
    func showSampleHistory(_ use: [Double], endingAt end: Date = Date()) {
        var time = end.addingTimeInterval(-4 * Double(use.count))
        for value in use {
            history.append(value, at: time)
            time += 4
        }
    }
}
