import AppKit
import CryptoKit
import Foundation
import os
import Security

/// A problem with an update, in plain words for the window and Settings.
struct UpdateProblem: Error {
    let message: String

    init(_ message: String) {
        self.message = message
    }
}

/// Looks for new versions of Baro and installs one when the person says so (Phase 5, 2026-12-05).
///
/// **Checking.** Each release on Baro's GitHub page carries `latest.json` (`UpdateFeed`). A
/// minute after Baro opens, and then every 6 hours (an hour after a failed try), Baro reads the
/// newest release's copy, unless "Check for new versions automatically" is off in Settings.
/// Only that small file is fetched; nothing about the Mac is sent. If it lists a newer version
/// this Mac can run, the menu shows a line under the Mac's name, and the update window opens by
/// itself, once for each new version, without taking the keyboard (the owner's choice A).
///
/// **Installing**, after Install Now. The zip may only come from Baro's own releases page. It
/// must match its SHA-256 and carry a valid signature from the release key, whose public half
/// is in Info.plist (`BaroUpdatePublicKey`; a copy built without it installs nothing). Inside
/// must be Baro (the same bundle id) in the promised version, with an intact code signature.
/// A small script then waits for Baro to quit, moves the old copy aside, copies the new one in
/// (putting the old one back if that fails), clears the quarantine mark and opens it. If Baro
/// then starts as the old version, the window says the update didn't finish.
///
/// **Testing**, by launch arguments only (never settings): `--test-update-feed <url>` reads
/// another feed, whose files must sit next to it, and checks after 2 s instead of a minute;
/// `--test-pretend-version <v>` acts as that older version; `--test-install-now` (with a test
/// feed) installs what it finds without asking and opens no windows. `release.sh` prints the
/// line that tries a test release on this Mac.
@MainActor
final class Updater: ObservableObject {
    enum CheckState: Equatable {
        case notYet
        case checking
        case done
        case failed(String)
    }

    enum InstallState: Equatable {
        case idle
        case downloading(received: Int64, total: Int64)
        case installing
        case failed(String)
    }

    static let releasesPage = "https://github.com/Ava-AgentOne/Baro/releases"
    private static let officialFeed = releasesPage + "/latest/download/latest.json"
    private static let officialDownloads = releasesPage + "/download/"
    private static let checkEvery: TimeInterval = 6 * 60 * 60
    private static let log = Logger(subsystem: "com.avaagentone.baro", category: "update")

    @Published private(set) var checkState: CheckState = .notYet
    @Published private(set) var installState: InstallState = .idle
    /// The newer version the last check found, if any.
    @Published private(set) var release: UpdateFeed?
    @Published private(set) var lastCheck: Date?

    /// The menu shows or hides its line.
    var onReleaseChange: (() -> Void)?
    /// Opens the update window; `activate` false shows it without taking the keyboard.
    var onShowWindow: ((_ activate: Bool) -> Void)?

    /// The version this copy reports (a pretend one while testing).
    let currentVersion: String
    private let bundleVersion: String
    private let feedURL: URL
    private let allowedPrefix: String
    private let testing: Bool
    private let installWithoutAsking: Bool
    private let session: URLSession
    private var timer: Timer?
    private var downloadTask: URLSessionDownloadTask?
    private var progressTimer: Timer?

    init(arguments: [String] = CommandLine.arguments) {
        bundleVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        currentVersion = Self.value(after: "--test-pretend-version", in: arguments) ?? bundleVersion
        if let text = Self.value(after: "--test-update-feed", in: arguments), let url = URL(string: text) {
            feedURL = url
            allowedPrefix = url.deletingLastPathComponent().absoluteString
            testing = true
        } else {
            feedURL = URL(string: Self.officialFeed)!
            allowedPrefix = Self.officialDownloads
            testing = false
        }
        installWithoutAsking = testing && arguments.contains("--test-install-now")
        let configuration = URLSessionConfiguration.ephemeral
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.timeoutIntervalForRequest = 30
        configuration.httpAdditionalHeaders = ["User-Agent": "Baro/\(bundleVersion)"]
        session = URLSession(configuration: configuration)
        lastCheck = UserDefaults.standard.object(forKey: Settings.Key.lastUpdateCheck) as? Date
    }

    /// Once Baro runs: says how an update it started ended, tidies its downloads, and plans the
    /// first check.
    func start() {
        reportLastAttempt()
        try? FileManager.default.removeItem(at: Self.downloads)
        schedule(after: testing ? 2 : 60)
    }

    /// A setting changed: switching the automatic checks on or off takes effect now.
    func settingsChanged() {
        if automaticChecks {
            if timer == nil, checkState != .checking { schedule(after: 60) }
        } else {
            timer?.invalidate()
            timer = nil
        }
    }

    /// "Check Now" in Settings.
    func checkNow() {
        Task { await check() }
    }

    /// Reads the feed; true if it lists a newer version this Mac can run.
    @discardableResult
    func check() async -> Bool {
        if checkState == .checking { return release != nil }
        checkState = .checking
        do {
            let feed = try await fetchFeed()
            let now = Date()
            lastCheck = now
            UserDefaults.standard.set(now, forKey: Settings.Key.lastUpdateCheck)
            let newer = VersionNumber.compare(currentVersion, feed.version) < 0
            let runsHere = feed.minimumSystemVersion.map(VersionNumber.systemIsAtLeast) ?? true
            setRelease(newer && runsHere ? feed : nil)
            checkState = .done
            note("checked: the newest is \(feed.version), this copy is \(currentVersion)")
        } catch {
            checkState = .failed(Self.plain(error))
            note("check failed: \(Self.plain(error))")
        }
        return release != nil
    }

    /// Install Now: downloads, checks and installs the newer version, then quits so the last
    /// step can swap the app.
    func install() {
        guard let release else { return }
        switch installState {
        case .downloading, .installing: return
        case .idle, .failed: break
        }
        Task { await install(release) }
    }

    /// Cancel, while it downloads.
    func cancel() {
        downloadTask?.cancel()
    }

    /// The window closed: a problem it showed is done with.
    func windowClosed() {
        if case .failed = installState { installState = .idle }
    }

    func openDownloadPage() {
        if let url = URL(string: Self.releasesPage + "/latest") { NSWorkspace.shared.open(url) }
    }

    /// For `--render`: a made-up newer version and stage, to draw the window and the menu line.
    func showSample(_ feed: UpdateFeed?, install: InstallState) {
        release = feed
        installState = install
    }

    // MARK: Checking

    private var automaticChecks: Bool { testing || Settings.checkForUpdates }

    private func schedule(after delay: TimeInterval) {
        timer?.invalidate()
        timer = nil
        guard automaticChecks else { return }
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.automaticCheck() }
        }
        timer.tolerance = min(delay / 10, 300)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func automaticCheck() {
        timer = nil
        Task {
            if await check(), let release {
                if installWithoutAsking {
                    install()
                } else if UserDefaults.standard.string(forKey: Settings.Key.updateWindowShown) != release.version {
                    // Choice A (2026-12-05): the window opens by itself, once for each new version.
                    UserDefaults.standard.set(release.version, forKey: Settings.Key.updateWindowShown)
                    onShowWindow?(false)
                }
            }
            // Offline (at login, say): try again in an hour rather than in 6.
            if case .failed = checkState {
                schedule(after: 60 * 60)
            } else {
                schedule(after: Self.checkEvery)
            }
        }
    }

    private func fetchFeed() async throws -> UpdateFeed {
        let (data, response) = try await session.data(from: feedURL)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw UpdateProblem(http.statusCode == 404
                ? "No version of Baro has been published yet."
                : "Baro's release page answered with an error (\(http.statusCode)).")
        }
        do {
            return try JSONDecoder().decode(UpdateFeed.self, from: data)
        } catch {
            throw UpdateProblem("Baro's release page sent something Baro couldn't read.")
        }
    }

    private func setRelease(_ feed: UpdateFeed?) {
        guard feed != release else { return }
        release = feed
        onReleaseChange?()
    }

    // MARK: Installing

    private func install(_ release: UpdateFeed) async {
        do {
            if let reason = Self.cannotReplaceReason() { throw UpdateProblem(reason) }
            guard let key = Self.releaseKey() else {
                throw UpdateProblem("This copy of Baro was built without its release key, so it can't check an update. Download the new version from Baro's page instead.")
            }
            let folder = try Self.freshFolder()
            installState = .downloading(received: 0, total: release.mac.size ?? 0)
            let zip = try await download(release.mac, into: folder)
            installState = .installing
            let version = release.version
            let file = release.mac
            let app = try await Task.detached(priority: .userInitiated) {
                try Self.unpackChecked(zip: zip, file: file, version: version, key: key, folder: folder)
            }.value
            try Self.startSwap(to: app, folder: folder)
            UserDefaults.standard.set(version, forKey: Settings.Key.updateAttempt)
            note("installing \(version): Baro quits now and the new copy opens")
            try? await Task.sleep(nanoseconds: 800_000_000)   // the window says so first
            NSApp.terminate(nil)
        } catch let error as URLError where error.code == .cancelled {
            installState = .idle
        } catch {
            installState = .failed(Self.plain(error))
            note("install failed: \(Self.plain(error))")
        }
    }

    private func download(_ file: UpdateFile, into folder: URL) async throws -> URL {
        guard file.url.hasPrefix(allowedPrefix), let url = URL(string: file.url) else {
            throw UpdateProblem("The update isn't on Baro's own release page, so it wasn't downloaded.")
        }
        // A fixed name: the feed decides what is downloaded, never where it goes.
        let target = folder.appendingPathComponent("update.zip")
        defer {
            progressTimer?.invalidate()
            progressTimer = nil
            downloadTask = nil
        }
        return try await withCheckedThrowingContinuation { continuation in
            let task = session.downloadTask(with: url) { location, response, error in
                do {
                    if let error { throw error }
                    if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                        throw UpdateProblem("The download failed (Baro's release page answered \(http.statusCode)).")
                    }
                    guard let location else { throw UpdateProblem("The download failed.") }
                    try? FileManager.default.removeItem(at: target)
                    try FileManager.default.moveItem(at: location, to: target)
                    continuation.resume(returning: target)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
            downloadTask = task
            watchProgress(of: task, expected: file.size ?? 0)
            task.resume()
        }
    }

    private func watchProgress(of task: URLSessionDownloadTask, expected: Int64) {
        progressTimer?.invalidate()
        let timer = Timer(timeInterval: 0.15, repeats: true) { [weak self, weak task] _ in
            MainActor.assumeIsolated {
                guard let self, let task, case .downloading = self.installState else { return }
                let total = task.countOfBytesExpectedToReceive > 0 ? task.countOfBytesExpectedToReceive : expected
                self.installState = .downloading(received: task.countOfBytesReceived, total: total)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        progressTimer = timer
    }

    /// Checks the download (check code, then the release key's signature), unpacks it and
    /// checks what is inside. Runs off the main thread.
    nonisolated private static func unpackChecked(zip: URL, file: UpdateFile, version: String,
                                                  key: Curve25519.Signing.PublicKey, folder: URL) throws -> URL {
        let data = try Data(contentsOf: zip)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard digest == file.sha256.lowercased() else {
            throw UpdateProblem("The download didn't match its check code, so nothing was installed. Try again later.")
        }
        guard let signature = Data(base64Encoded: file.signature), key.isValidSignature(signature, for: data) else {
            throw UpdateProblem("The download isn't signed with Baro's release key, so nothing was installed.")
        }
        let unpacked = folder.appendingPathComponent("unpacked", isDirectory: true)
        try? FileManager.default.removeItem(at: unpacked)
        try run("/usr/bin/ditto", ["-x", "-k", zip.path, unpacked.path])
        let app = unpacked.appendingPathComponent("Baro.app", isDirectory: true)
        let info = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))
        guard info?["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier,
              info?["CFBundleShortVersionString"] as? String == version else {
            throw UpdateProblem("The download didn't hold Baro \(version), so nothing was installed.")
        }
        guard codeIsIntact(app) else {
            throw UpdateProblem("The new copy of Baro is damaged, so nothing was installed.")
        }
        return app
    }

    /// Writes the last step as a small script and starts it in its own session, so it outlives
    /// Baro however Baro was started. It waits for Baro to quit (and ends it after 15 s).
    nonisolated private static func startSwap(to newApp: URL, folder: URL) throws {
        let pid = getpid()
        let script = folder.appendingPathComponent("swap.sh")
        let lines = [
            "#!/bin/bash",
            "# Written by Baro to finish an update: waits until Baro has quit, moves the old copy",
            "# aside, copies the new one in (or puts the old one back if that fails) and opens it.",
            "exec >>\(quoted(folder.appendingPathComponent("swap.log").path)) 2>&1",
            "OLD=\(quoted(Bundle.main.bundleURL.path))",
            "NEW=\(quoted(newApp.path))",
            "for i in $(seq 1 150); do kill -0 \(pid) 2>/dev/null || break; sleep 0.1; done",
            "if kill -0 \(pid) 2>/dev/null; then kill \(pid); sleep 1; fi",
            "rm -rf \"$OLD.previous\"",
            "if mv \"$OLD\" \"$OLD.previous\"; then",
            "  if /usr/bin/ditto \"$NEW\" \"$OLD\"; then",
            "    rm -rf \"$OLD.previous\"",
            "    echo \"swapped in the new copy\"",
            "  else",
            "    echo \"copying the new copy failed: put the old one back\"",
            "    rm -rf \"$OLD\"",
            "    mv \"$OLD.previous\" \"$OLD\"",
            "  fi",
            "else",
            "  echo \"couldn't move the old copy aside: nothing changed\"",
            "fi",
            "/usr/bin/xattr -dr com.apple.quarantine \"$OLD\" 2>/dev/null",
            "/usr/bin/touch \"$OLD\"",
            "/usr/bin/open \"$OLD\"",
            "",
        ]
        try lines.joined(separator: "\n").write(to: script, atomically: true, encoding: .utf8)

        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        defer { posix_spawnattr_destroy(&attributes) }
        posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_SETSID | POSIX_SPAWN_CLOEXEC_DEFAULT))
        var actions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&actions)
        defer { posix_spawn_file_actions_destroy(&actions) }
        for descriptor: Int32 in 0...2 {
            posix_spawn_file_actions_addopen(&actions, descriptor, "/dev/null", descriptor == 0 ? O_RDONLY : O_WRONLY, 0)
        }
        let words: [String] = ["/bin/bash", script.path]
        var argv: [UnsafeMutablePointer<CChar>?] = words.map { strdup($0) } + [nil]
        defer { argv.forEach { free($0) } }
        var child: pid_t = 0
        guard posix_spawn(&child, "/bin/bash", &actions, &attributes, &argv, environ) == 0 else {
            throw UpdateProblem("Baro couldn't start the last step of the update, so nothing was installed.")
        }
    }

    /// Why this copy can't replace itself, or nil if it can.
    nonisolated static func cannotReplaceReason() -> String? {
        let app = Bundle.main.bundleURL
        if app.pathExtension != "app" || app.path.contains("/AppTranslocation/") {
            return "Baro can only replace itself when it's in your Applications folder. Drag Baro into Applications, open it from there, then choose Install again."
        }
        if !FileManager.default.isWritableFile(atPath: app.deletingLastPathComponent().path) {
            return "Baro isn't allowed to change the folder it's in. Download the new version from Baro's page instead."
        }
        return nil
    }

    /// The public half of the release key, from Info.plist.
    nonisolated static func releaseKey() -> Curve25519.Signing.PublicKey? {
        guard let text = Bundle.main.object(forInfoDictionaryKey: "BaroUpdatePublicKey") as? String,
              let data = Data(base64Encoded: text) else { return nil }
        return try? Curve25519.Signing.PublicKey(rawRepresentation: data)
    }

    // MARK: Helpers

    /// ~/Library/Caches/<bundle id>/Update: the download, the unpacked app and the last step's log.
    nonisolated private static var downloads: URL {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return caches.appendingPathComponent(Bundle.main.bundleIdentifier ?? "Baro", isDirectory: true)
            .appendingPathComponent("Update", isDirectory: true)
    }

    nonisolated private static func freshFolder() throws -> URL {
        let folder = downloads.appendingPathComponent("pending", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// Baro quit to install a version; if it started again as an older one, say so.
    private func reportLastAttempt() {
        guard let attempted = UserDefaults.standard.string(forKey: Settings.Key.updateAttempt) else { return }
        UserDefaults.standard.removeObject(forKey: Settings.Key.updateAttempt)
        let log = Self.downloads.appendingPathComponent("pending/swap.log")
        if let text = try? String(contentsOf: log, encoding: .utf8) {
            note("the update to \(attempted): \(text.trimmingCharacters(in: .whitespacesAndNewlines))")
        }
        if VersionNumber.compare(bundleVersion, attempted) < 0 {
            installState = .failed("Baro couldn't replace itself with version \(attempted), so this is still \(bundleVersion). Download the new version from Baro's page instead.")
            onShowWindow?(false)
        }
    }

    nonisolated private static func run(_ tool: String, _ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw UpdateProblem("The download couldn't be unpacked, so nothing was installed.")
        }
    }

    nonisolated private static func codeIsIntact(_ app: URL) -> Bool {
        var code: SecStaticCode?
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code else { return false }
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate)
        return SecStaticCodeCheckValidity(code, flags, nil) == errSecSuccess
    }

    nonisolated private static func quoted(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    nonisolated private static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    nonisolated private static func plain(_ error: Error) -> String {
        if let problem = error as? UpdateProblem { return problem.message }
        if let error = error as? URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost,
                 .timedOut, .dnsLookupFailed, .internationalRoamingOff, .dataNotAllowed:
                return "Baro couldn't reach the internet."
            default:
                return "Baro couldn't reach its release page (\(error.localizedDescription))."
            }
        }
        return error.localizedDescription
    }

    /// Into the system log (Console, subsystem com.avaagentone.baro), and onto the terminal while
    /// testing. Versions and plain messages only: no paths.
    private func note(_ text: String) {
        Self.log.notice("\(text, privacy: .public)")
        if testing { FileHandle.standardError.write(Data("update: \(text)\n".utf8)) }
    }
}
