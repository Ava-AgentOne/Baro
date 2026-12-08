import AppKit

final class CPUModule: TelemetryModule {
    let id = "cpu"
    let title = "CPU"
    let rowIcon: RowIcon? = .symbol("cpu")
    let isAvailable = true
    let menuInterval: TimeInterval = 1

    let chip: String
    let groups: [CoreGroup]
    private let groupOfCore: [Int]
    private let groupOfClusterType: [String: Int]
    private let temperatures: Temperatures?

    private(set) var total = 0.0
    private(set) var user = 0.0
    private(set) var system = 0.0
    /// Each core's use, in the kernel's core order.
    private(set) var perCore: [Double] = []
    /// The last 16 seconds, for the moving-graph icon.
    private(set) var history = History(capacity: 16)
    /// User and system use for the panel's graph, up to a day, saved across restarts.
    var graph = HistoryStore.shared.series("cpu", channels: 2)
    private(set) var temperature: TemperatureReading?
    /// The temperature for the panel's graph, up to a day, saved across restarts (2026-12-08): one
    /// line per core group where the sensors are tied to the groups (M5 Pro: Super, Performance),
    /// else one for the whole CPU. Made once the sensors are found.
    private(set) var heatGraph: GraphSeries?
    /// Average speed while working, over the whole CPU and per core group (nil: unknown).
    private(set) var speed: Double?
    private(set) var groupSpeeds: [Double?] = []
    /// The busiest apps; refreshed only while the CPU panel is open.
    let processes = ProcessList()
    var onAppsUpdated: (() -> Void)?

    private var lastTemperatureRead: Date?
    private var lastSpeedRead: Date?
    /// Set up on the first menu open; costs about 5 ms a reading, so only read while open.
    private lazy var frequency: CPUFrequency? = CPUFrequency()
    private var last: [CoreTicks]

    init(profile: HardwareProfile, temperatures: Temperatures?) {
        chip = profile.chip
        groups = profile.coreGroups
        groupOfCore = profile.groupOfCore
        groupOfClusterType = profile.groupOfClusterType
        self.temperatures = temperatures
        last = HostCPU.perCoreTicks()
    }

    func sample(_ level: SampleLevel) {
        readUsage()
        // Temperature: every 2 s while the menu is open; every 4 s while it is closed (since
        // 2026-12-08, for the graph), then every sensor at once (`readForGraph`).
        let sinceTemperature = lastTemperatureRead.map { Date().timeIntervalSince($0) } ?? .infinity
        if sinceTemperature >= (level >= .menu ? 1.9 : 3.9) {
            temperature = level >= .menu ? temperatures?.read(.cpu) : temperatures?.readForGraph(.cpu)
            if let temperature { record(temperature) }
            lastTemperatureRead = Date()
        }
        // Speed: every 2 s while the menu is open. The first reading after opening only starts
        // the measuring window, so the last known speed stays up until a fresh one arrives.
        if level >= .menu, lastSpeedRead.map({ Date().timeIntervalSince($0) >= 1.9 }) ?? true {
            if let clusters = frequency?.sample() { readSpeeds(clusters) }
            lastSpeedRead = Date()
        }
        if level == .panel {
            processes.refresh { [weak self] in self?.onAppsUpdated?() }
        }
    }

    /// Adds a temperature to the graph: each core group's, or the whole CPU's average.
    private func record(_ reading: TemperatureReading) {
        guard let lines = temperatures?.cpuLines else { return }
        if heatGraph?.channels != lines {
            heatGraph = HistoryStore.shared.series("cpu-temperature", channels: lines)
        }
        let values = lines == 1 ? [reading.average] : reading.groups.compactMap { $0 }
        if values.count == lines { heatGraph?.add(values) }
    }

    /// What each line of the temperature graph is: the core groups' names, or "Temperature".
    var heatLineNames: [String] {
        guard let channels = heatGraph?.channels ?? temperatures?.cpuLines, channels > 1, channels == groups.count else {
            return ["Temperature"]
        }
        return groups.map(\.name)
    }

    /// Whether this Mac's CPU has temperature sensors Baro knows (nil: still looking).
    var hasTemperature: Bool? {
        guard let temperatures, temperatures.isDiscovered else { return temperatures == nil ? false : nil }
        return temperatures.sensorCount(.cpu) > 0
    }

    /// Busy-weighted averages: a cluster that worked longer counts for more.
    private func readSpeeds(_ clusters: [CPUFrequency.Cluster]) {
        func average(_ list: [CPUFrequency.Cluster]) -> Double? {
            let known = list.filter { $0.mhz != nil && $0.busy > 0 }
            let busy = known.reduce(0) { $0 + $1.busy }
            guard busy > 0 else { return nil }
            return known.reduce(0) { $0 + $1.mhz! * $1.busy } / busy
        }
        speed = average(clusters) ?? speed
        groupSpeeds = groups.indices.map { group in
            average(clusters.filter { groupOfClusterType[$0.type] == group })
        }
    }

    private func readUsage() {
        let now = HostCPU.perCoreTicks()
        defer { last = now }
        guard !now.isEmpty, now.count == last.count else { return }

        var userTicks: UInt64 = 0, systemTicks: UInt64 = 0, idleTicks: UInt64 = 0
        var cores: [Double] = []
        cores.reserveCapacity(now.count)
        for (new, old) in zip(now, last) {
            let u = UInt64(new.user &- old.user) + UInt64(new.nice &- old.nice)
            let s = UInt64(new.system &- old.system)
            let i = UInt64(new.idle &- old.idle)
            userTicks += u
            systemTicks += s
            idleTicks += i
            let all = u + s + i
            cores.append(all == 0 ? 0 : Double(u + s) / Double(all))
        }
        let all = userTicks + systemTicks + idleTicks
        guard all > 0 else { return }
        user = Double(userTicks) / Double(all)
        system = Double(systemTicks) / Double(all)
        total = min(1, user + system)
        perCore = cores
        history.append(total)

        graph.add([user, system])
    }

    /// The cores sorted into their groups, fastest group first, each in kernel order.
    var coresByGroup: [[Double]] {
        var result = Array(repeating: [Double](), count: max(1, groups.count))
        for (core, use) in perCore.enumerated() {
            let group = core < groupOfCore.count ? groupOfCore[core] : 0
            result[min(group, result.count - 1)].append(use)
        }
        return result
    }

    /// The apps using the most CPU, helpers included (empty until two readings exist).
    var busiestApps: [AppUsage] {
        Array(processes.apps.filter { $0.cpu > 0.0005 }.sorted { $0.cpu > $1.cpu }.prefix(5))
    }

    /// The row shows temperature and speed, as in the approved picture ("46° · 3.54 GHz");
    /// until the speed is known it shows user and system use instead.
    var row: RowSummary {
        var parts: [String] = []
        if let temperature { parts.append(Format.celsius(temperature.average)) }
        if let speed {
            parts.append(Format.gigahertz(speed))
        } else {
            parts.append("User \(Format.percent(user)) · System \(Format.percent(system))")
        }
        return RowSummary(value: Format.percent(total), detail: parts.joined(separator: " · "), fraction: total)
    }

    func makePanelView() -> NSView? {
        CPUPanelView(module: self)
    }
}

extension CPUModule {
    /// `--render` only: made-up use before the live readings, so a picture of the panel shows a
    /// graph (a fresh process has only a few seconds of its own). Like the sample apps.
    func showSampleGraph(_ graph: GraphSeries) {
        self.graph = graph
    }

    /// `--render` only: made-up temperatures, one channel per core group.
    func showSampleHeat(_ graph: GraphSeries) {
        heatGraph = graph
    }

    /// `--render` only: a made-up temperature now, to fit the made-up graph.
    func showSampleTemperature(_ reading: TemperatureReading) {
        temperature = reading
    }
}
