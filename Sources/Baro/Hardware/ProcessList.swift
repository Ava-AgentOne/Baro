import AppKit
import Darwin
import UniformTypeIdentifiers

/// One app's share of the Mac, with its helper processes added in
/// (Safari's web pages, Chrome's helpers…).
struct AppUsage {
    let name: String
    let bundlePath: String?   // for its icon
    var memory: UInt64        // resident memory, bytes
    var cpu: Double           // share of one core, 0...n
    var diskRead: Double      // bytes per second
    var diskWrite: Double     // bytes per second
    var networkIn: Double = 0 // bytes per second, received (the Network panel)
    var networkOut: Double = 0 // bytes per second, sent
    var energy: Double = 0     // milliwatts of processor work (the Battery panel)
}

/// The busiest apps, from `/bin/ps`. `ps` is the only way a normal app sees root-owned
/// processes such as WindowServer; it costs 20–40 ms, so it runs off the main thread and
/// only while a panel that shows apps is open.
final class ProcessList {
    private(set) var apps: [AppUsage] = []
    private(set) var lastUpdate: Date?
    private var running = false
    // Touched only by the background refresh (one at a time).
    private var identities: [Int32: (name: String, bundle: String?)] = [:]
    private var previousCPUTime: [Int32: Double] = [:]
    private var previousDisk: [Int32: (read: UInt64, written: UInt64)] = [:]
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

    /// A fixed list in place of this Mac's own apps, for the `--render` pictures: they go into
    /// the Design folder, which is published, so they show no one's own apps (2026-12-05).
    func showSample(_ sample: [AppUsage]) {
        apps = sample
        lastUpdate = Date()
    }

    private func collect() -> [AppUsage] {
        let now = Date()
        let elapsed = previousTime.map { now.timeIntervalSince($0) }
        var cpuTimes: [Int32: Double] = [:]
        var diskTotals: [Int32: (read: UInt64, written: UInt64)] = [:]
        var known: [Int32: (name: String, bundle: String?)] = [:]
        var byName: [String: AppUsage] = [:]

        for line in Self.runPS().split(separator: "\n") {
            let fields = line.split(separator: " ", maxSplits: 3, omittingEmptySubsequences: true)
            guard fields.count == 4, let pid = Int32(fields[0]), let rssKB = UInt64(fields[2]) else { continue }
            let cpuTime = Self.seconds(String(fields[1]))
            cpuTimes[pid] = cpuTime
            let identity = identities[pid] ?? Self.identify(pid: pid, command: String(fields[3]))
            known[pid] = identity

            var cpu = 0.0, read = 0.0, write = 0.0
            if let elapsed, elapsed > 0, let before = previousCPUTime[pid] {
                cpu = max(0, (cpuTime - before) / elapsed)
            }
            // Disk use per process; root-owned processes refuse this, and simply show none.
            if let disk = Self.diskTotals(pid) {
                diskTotals[pid] = disk
                // Counters that went back belong to a new process that reused the number.
                if let elapsed, elapsed > 0, let before = previousDisk[pid],
                   disk.read >= before.read, disk.written >= before.written {
                    read = Double(disk.read - before.read) / elapsed
                    write = Double(disk.written - before.written) / elapsed
                }
            }
            var app = byName[identity.name]
                ?? AppUsage(name: identity.name, bundlePath: identity.bundle, memory: 0, cpu: 0, diskRead: 0, diskWrite: 0)
            app.memory += rssKB * 1024
            app.cpu += cpu
            app.diskRead += max(0, read)
            app.diskWrite += max(0, write)
            byName[identity.name] = app
        }
        identities = known
        previousCPUTime = cpuTimes
        previousDisk = diskTotals
        previousTime = now
        return Array(byName.values)
    }

    private static func runPS() -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-Ao", "pid=,time=,rss=,ucomm="]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return "" }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }

    /// Bytes a process has read from and written to disk since it started.
    private static func diskTotals(_ pid: Int32) -> (read: UInt64, written: UInt64)? {
        var info = rusage_info_v2()
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(pid, RUSAGE_INFO_V2, $0)
            }
        }
        return result == 0 ? (info.ri_diskio_bytesread, info.ri_diskio_byteswritten) : nil
    }

    /// "1:02.50" or "1:02:03" (as ps prints CPU time) → seconds.
    private static func seconds(_ text: String) -> Double {
        text.split(separator: ":").reversed().enumerated().reduce(0) { total, part in
            total + (Double(part.element) ?? 0) * pow(60, Double(part.offset))
        }
    }

    /// The app a process belongs to: its own .app, or the app responsible for it
    /// (Safari for its web pages), or a plain name for system processes. Also used for the
    /// Network panel's apps (`NetworkDetails`).
    static func identify(pid: Int32, command: String) -> (name: String, bundle: String?) {
        if let bundle = appBundle(of: pid) ?? responsiblePID(pid).flatMap(appBundle(of:)) {
            return (displayName(ofBundle: bundle), bundle)
        }
        // ps cuts command names to 16 letters; the executable's own file name is complete
        // (readable for the user's own processes, not for root-owned ones).
        let name = executablePath(of: pid).map { ($0 as NSString).lastPathComponent }
            ?? command.trimmingCharacters(in: .whitespaces)
        return (friendlyNames[name] ?? name, nil)
    }

    /// The name the app shows people ("Windows App"), not its file name.
    private static func displayName(ofBundle path: String) -> String {
        if let bundle = Bundle(path: path) {
            for key in ["CFBundleDisplayName", "CFBundleName"] {
                let value = bundle.localizedInfoDictionary?[key] ?? bundle.infoDictionary?[key]
                if let name = value as? String, !name.isEmpty { return name }
            }
        }
        let file = (path as NSString).lastPathComponent
        return file.hasSuffix(".app") ? String(file.dropLast(4)) : file
    }

    private static func executablePath(of pid: Int32) -> String? {
        var buffer = [CChar](repeating: 0, count: 4096)
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { return nil }
        let path = buffer.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
        return path.isEmpty ? nil : path
    }

    private static func appBundle(of pid: Int32) -> String? {
        guard let path = executablePath(of: pid), let range = path.range(of: ".app/") else { return nil }
        return String(path[path.startIndex..<range.lowerBound]) + ".app"
    }

    /// macOS's own "who launched this helper" link (the same one Activity Monitor uses).
    private static let responsibleFunction: (@convention(c) (Int32) -> Int32)? = {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_get_pid_responsible_for_pid") else {
            return nil
        }
        return unsafeBitCast(symbol, to: (@convention(c) (Int32) -> Int32).self)
    }()

    private static func responsiblePID(_ pid: Int32) -> Int32? {
        guard let function = responsibleFunction else { return nil }
        let responsible = function(pid)
        return responsible > 0 && responsible != pid ? responsible : nil
    }

    /// Plain names for busy system processes people often wonder about.
    private static let friendlyNames: [String: String] = [
        "kernel_task": "macOS",
        "com.apple.WebKit.WebContent": "Web pages",
        "com.apple.WebKit.GPU": "Web graphics",
        "com.apple.WebKit.Networking": "Web downloads",
        "mds_stores": "Spotlight", "mds": "Spotlight", "mdworker_shared": "Spotlight", "mdworker": "Spotlight",
        "backupd": "Time Machine",
        "coreaudiod": "Sound (coreaudiod)",
        "photoanalysisd": "Photos analysis", "mediaanalysisd": "Photos analysis",
        "softwareupdated": "Software Update",
        "bird": "iCloud Drive", "cloudd": "iCloud",
        "mDNSResponder": "Name lookups (mDNSResponder)",
        "nsurlsessiond": "Background downloads",
        "apsd": "Notifications (apsd)",
    ]
}

/// App icons for the panels, looked up once per app.
enum AppIcons {
    private static var cache: [String: NSImage] = [:]
    private static let generic = NSWorkspace.shared.icon(for: .unixExecutable)

    static func icon(for bundlePath: String?) -> NSImage {
        guard let bundlePath else { return generic }
        if let cached = cache[bundlePath] { return cached }
        let icon = NSWorkspace.shared.icon(forFile: bundlePath)
        cache[bundlePath] = icon
        return icon
    }
}
