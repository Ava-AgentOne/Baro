import Foundation

/// The Network panel's slower readings: each app's network use (from `/usr/bin/nettop`) and the
/// Wi-Fi's details. Read off the main thread, and only while the panel is open, like the other
/// panels' app lists. One look with nettop takes about 10 ms and needs no admin rights.
final class NetworkDetails {
    private(set) var apps: [AppUsage] = []
    private(set) var wifi: WiFiDetails?
    private(set) var lastUpdate: Date?
    private var running = false
    // Touched only by the background refresh (one at a time).
    private var identities: [Int32: (name: String, bundle: String?)] = [:]
    private var previous: [Int32: (received: UInt64, sent: UInt64)] = [:]
    private var previousTime: Date?

    /// Starts a refresh unless one is running or the last one is under `minimumAge` old.
    /// `done` runs on the main thread.
    func refresh(minimumAge: TimeInterval = 2.5, readWiFi: Bool, done: @escaping () -> Void) {
        if running { return }
        if let lastUpdate, Date().timeIntervalSince(lastUpdate) < minimumAge { return }
        running = true
        DispatchQueue.global(qos: .utility).async {
            let apps = self.collect()
            let wifi = readWiFi ? WiFiDetails.read() : nil
            DispatchQueue.main.async {
                self.apps = apps
                self.wifi = wifi
                self.lastUpdate = Date()
                self.running = false
                done()
            }
        }
    }

    /// The same work, right now (for `--selftest`).
    func refreshNow(readWiFi: Bool) {
        apps = collect()
        wifi = readWiFi ? WiFiDetails.read() : nil
        lastUpdate = Date()
    }

    /// Made-up apps and Wi-Fi details for the `--render` pictures, which are published.
    func showSample(_ apps: [AppUsage], wifi: WiFiDetails?) {
        self.apps = apps
        self.wifi = wifi
        lastUpdate = Date()
    }

    /// The apps moving the most data right now (helpers counted with their app).
    var busiestApps: [AppUsage] {
        Array(apps.filter { $0.networkIn + $0.networkOut >= 1000 }
            .sorted { $0.networkIn + $0.networkOut > $1.networkIn + $1.networkOut }.prefix(5))
    }

    private func collect() -> [AppUsage] {
        let now = Date()
        let elapsed = previousTime.map { now.timeIntervalSince($0) }
        var totals: [Int32: (received: UInt64, sent: UInt64)] = [:]
        var known: [Int32: (name: String, bundle: String?)] = [:]
        var byName: [String: AppUsage] = [:]

        // Lines look like "Safari.512,10234,2048,": the process's name and number, then the
        // bytes it received and sent. The name comes from another program: shown as plain text.
        for line in Self.runNettop().split(separator: "\n") {
            var fields = line.split(separator: ",", omittingEmptySubsequences: false)
            if fields.last?.isEmpty == true { fields.removeLast() }
            guard fields.count >= 3, let sent = UInt64(fields[fields.count - 1]),
                  let received = UInt64(fields[fields.count - 2]) else { continue }
            let label = fields[0..<(fields.count - 2)].joined(separator: ",")
            guard let dot = label.lastIndex(of: "."), let pid = Int32(label[label.index(after: dot)...]) else { continue }
            totals[pid] = (received, sent)
            let identity = identities[pid] ?? ProcessList.identify(pid: pid, command: String(label[..<dot]))
            known[pid] = identity

            var inRate = 0.0, outRate = 0.0
            // A count that went back means the process closed connections (or its number was
            // reused): nothing is counted for it this time.
            if let elapsed, elapsed > 0, let before = previous[pid], received >= before.received, sent >= before.sent {
                inRate = Double(received - before.received) / elapsed
                outRate = Double(sent - before.sent) / elapsed
            }
            var app = byName[identity.name]
                ?? AppUsage(name: identity.name, bundlePath: identity.bundle, memory: 0, cpu: 0, diskRead: 0, diskWrite: 0)
            app.networkIn += inRate
            app.networkOut += outRate
            byName[identity.name] = app
        }
        identities = known
        previous = totals
        previousTime = now
        return Array(byName.values)
    }

    private static func runNettop() -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/nettop")
        // One look (-L 1), one line per process (-P), only the byte counts, plain numbers (-x),
        // no address lookups (-n).
        process.arguments = ["-P", "-L", "1", "-J", "bytes_in,bytes_out", "-x", "-n"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return "" }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }
}
