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
    /// User and system use every 2 seconds over the last 2 minutes, for the panel's graph.
    private(set) var userHistory = History(capacity: 60)
    private(set) var systemHistory = History(capacity: 60)
    private(set) var temperature: TemperatureReading?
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
    private var lastHistoryPoint = Date()
    private var userSum = 0.0, systemSum = 0.0, readingsSinceHistory = 0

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
        // Temperature: every 2 s while the menu is open. The icon no longer needs it (since
        // 2026-12-05 the core bars are coloured by each core's use), so none with the menu closed.
        if level >= .menu, lastTemperatureRead.map({ Date().timeIntervalSince($0) >= 1.9 }) ?? true {
            temperature = temperatures?.read(.cpu)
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

        // One point per 2 seconds of time, whatever the update speed, so the panel's "Last 2
        // minutes" is true: the average of the readings since the last point, once for every
        // 2 seconds that passed. (Until 2026-12-05 it was one point per two readings, so with
        // updates every 2 or 5 seconds the graph covered 4 or 10 minutes.)
        userSum += user
        systemSum += system
        readingsSinceHistory += 1
        let time = Date()
        let slots = Int((time.timeIntervalSince(lastHistoryPoint) + 0.1) / 2)
        if slots >= 1 {
            for _ in 0..<min(slots, userHistory.capacity) {
                userHistory.append(userSum / Double(readingsSinceHistory))
                systemHistory.append(systemSum / Double(readingsSinceHistory))
            }
            userSum = 0
            systemSum = 0
            readingsSinceHistory = 0
            // Keep the 2-second rhythm; after a long gap (the Mac slept) start it again from now.
            lastHistoryPoint = slots > userHistory.capacity ? time : lastHistoryPoint.addingTimeInterval(Double(slots) * 2)
        }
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
    func showSampleHistory(user: [Double], system: [Double], endingAt end: Date = Date()) {
        var time = end.addingTimeInterval(-2 * Double(user.count))
        for (user, system) in zip(user, system) {
            userHistory.append(user, at: time)
            systemHistory.append(system, at: time)
            time += 2
        }
    }
}
