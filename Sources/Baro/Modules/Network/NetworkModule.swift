import AppKit

/// Download and upload speed, the connection in use, and (in its panel) the apps using the
/// network and the Wi-Fi's details. Added 2026-12-07 (pictures: Design/network).
final class NetworkModule: TelemetryModule {
    let id = "network"
    let title = "Network"
    let rowIcon: RowIcon? = .symbol("network")
    let isAvailable = true
    let menuInterval: TimeInterval = 1

    /// With the menu closed, the counters are read every 4 s for the 2-minute history (one
    /// cheap read, on the same wake-up as the SSD's and GPU's). Only 32 bits of each count reach
    /// Baro, and a link of 5 Gbit/s or more (10-gigabit Ethernet on a Mac Studio) could pass
    /// 4.29 GB in 4 s, so on such a link every 2 s.
    var backgroundInterval: TimeInterval? {
        (connection?.linkBitsPerSecond ?? 0) >= 5_000_000_000 ? 2 : 4
    }

    /// Bytes per second over the last reading.
    private(set) var downRate = 0.0
    private(set) var upRate = 0.0
    /// One point every 4 seconds over the last 2 minutes.
    private(set) var downHistory = History(capacity: 30)
    private(set) var upHistory = History(capacity: 30)
    private(set) var connection: NetworkConnection?
    /// The apps using the network and the Wi-Fi's details; read only while the panel is open.
    let details = NetworkDetails()
    var onDetailsUpdated: (() -> Void)?

    private var kinds: [String: NetworkKind] = [:]
    /// The interfaces there were when the kinds were last looked up (about 10 ms each time).
    private var namesAtKindsRead: Set<String> = []
    private var lastKindsRead = Date.distantPast
    private var lastConnectionRead = Date.distantPast
    private var last: (readings: [String: InterfaceReading], time: Date)?
    /// Bytes moved over the real connections since Baro started, built up from the changes.
    private var totalReceived: UInt64 = 0
    private var totalSent: UInt64 = 0
    private var hasRate = false
    private var historyStart: (received: UInt64, sent: UInt64, time: Date)?
    private var showingSample = false

    init() {
        let readings = NetworkInterfaces.read()
        kinds = NetworkInterfaces.kinds()
        namesAtKindsRead = Set(readings.keys)
        lastKindsRead = Date()
        last = (readings, Date())
        connection = NetworkInterfaces.connection(kinds: kinds, readings: readings)
        lastConnectionRead = Date()
    }

    func sample(_ level: SampleLevel) {
        guard !showingSample else { return }
        let now = Date()
        let readings = NetworkInterfaces.read()

        // A new interface (an adapter plugged in) is looked up, at most every 10 s. One that
        // macOS doesn't list as Wi-Fi or Ethernet isn't asked about again.
        let appeared = readings.keys.contains { $0.hasPrefix("en") && !namesAtKindsRead.contains($0) }
        if appeared, now.timeIntervalSince(lastKindsRead) >= 10 {
            kinds = NetworkInterfaces.kinds()
            namesAtKindsRead = Set(readings.keys)
            lastKindsRead = now
        }

        if let last {
            let seconds = now.timeIntervalSince(last.time)
            var received: UInt64 = 0, sent: UInt64 = 0
            for (name, reading) in readings where kinds[name] != nil {
                // An interface that just appeared is counted from its next reading.
                guard let before = last.readings[name] else { continue }
                received &+= NetworkInterfaces.change(from: before.received, to: reading.received,
                                                      linkBitsPerSecond: reading.linkBitsPerSecond, seconds: seconds)
                sent &+= NetworkInterfaces.change(from: before.sent, to: reading.sent,
                                                  linkBitsPerSecond: reading.linkBitsPerSecond, seconds: seconds)
            }
            totalReceived &+= received
            totalSent &+= sent
            if seconds > 0.2 {
                downRate = Double(received) / seconds
                upRate = Double(sent) / seconds
                hasRate = true
            }
        }
        last = (readings, now)

        if let start = historyStart {
            let seconds = now.timeIntervalSince(start.time)
            if seconds >= 3.9 {
                downHistory.append(Double(totalReceived &- start.received) / seconds)
                upHistory.append(Double(totalSent &- start.sent) / seconds)
                historyStart = (totalReceived, totalSent, now)
            }
        } else {
            historyStart = (totalReceived, totalSent, now)
        }

        // Which connection is in use: every 3 s while the menu is open, every 15 s otherwise.
        let connectionAge = now.timeIntervalSince(lastConnectionRead)
        if connectionAge >= (level >= .menu ? 3 : 15) {
            connection = NetworkInterfaces.connection(kinds: kinds, readings: readings)
            lastConnectionRead = now
        }

        if level == .panel {
            details.refresh(readWiFi: connection?.kind == .wifi) { [weak self] in self?.onDetailsUpdated?() }
        }
    }

    var row: RowSummary {
        guard hasRate else { return RowSummary(value: "–", detail: "Reading…", fraction: 0) }
        guard let connection else { return RowSummary(value: "–", detail: "Not connected", fraction: 0) }
        // The bar: how much of the connection's own speed is in use.
        let link = Double(connection.linkBitsPerSecond) / 8
        let fraction = link > 0 ? min(1, max(downRate, upRate) / link) : 0
        return RowSummary(value: Format.rate(downRate),
                          detail: "↑ \(Format.rate(upRate)) · \(connection.kind.rawValue)", fraction: fraction)
    }

    func makePanelView() -> NSView? {
        NetworkPanelView(module: self)
    }
}

extension NetworkModule {
    /// `--render` only: made-up readings in place of this Mac's (its address, its apps), since
    /// the pictures are published. Live reading stops for this copy of the module.
    func showSample(down: [Double], up: [Double], connection: NetworkConnection, wifi: WiFiDetails?, apps: [AppUsage],
                    endingAt end: Date = Date()) {
        showingSample = true
        var time = end.addingTimeInterval(-4 * Double(down.count))
        for (down, up) in zip(down, up) {
            downHistory.append(down, at: time)
            upHistory.append(up, at: time)
            time += 4
        }
        downRate = down.last ?? 0
        upRate = up.last ?? 0
        hasRate = true
        self.connection = connection
        details.showSample(apps, wifi: wifi)
    }
}
