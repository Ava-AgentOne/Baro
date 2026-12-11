import AppKit
import CoreMedia
import ScreenCaptureKit

/// The game overlay's FPS (2026-12-11, on request): macOS gives no app another app's frame rate,
/// so Baro counts how many new frames the screen in front shows each second, through macOS's
/// screen capture (ScreenCaptureKit), at a tiny 32 × 18 picture it never looks at. With a game in
/// full screen that is the game's frame rate, up to the display's refresh rate. It needs the Screen
/// Recording permission, and runs only while the overlay shows FPS. The overlay itself is left out
/// of every capture (`sharingType .none`), so its own updates don't count.
final class FrameCounter: NSObject, SCStreamOutput, SCStreamDelegate {
    /// Granted Screen Recording (asking nothing).
    static var isAllowed: Bool { CGPreflightScreenCaptureAccess() }

    /// Shows macOS's question once; after that, System Settings decides.
    @discardableResult
    static func askPermission() -> Bool { CGRequestScreenCaptureAccess() }

    static func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    private let queue = DispatchQueue(label: "Baro frame counter")
    private var stream: SCStream?
    private var displayID: CGDirectDisplayID?
    private var starting = false
    // On `queue`:
    private var frames = 0
    private var windowStart = Date()
    private var lastRate: Double?

    /// Counting on the screen in front; a no-op while it already counts there.
    func run(on screen: NSScreen?) {
        guard Self.isAllowed, !starting,
              let id = screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else { return }
        if stream != nil, id == displayID { return }
        stop()
        starting = true
        displayID = id
        SCShareableContent.getExcludingDesktopWindows(false, onScreenWindowsOnly: true) { [weak self] content, _ in
            DispatchQueue.main.async { self?.begin(content: content, displayID: id) }
        }
    }

    private func begin(content: SCShareableContent?, displayID: CGDirectDisplayID) {
        starting = false
        guard self.displayID == displayID, let display = content?.displays.first(where: { $0.displayID == displayID }) else { return }
        let configuration = SCStreamConfiguration()
        configuration.width = 32
        configuration.height = 18
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: 240)
        configuration.queueDepth = 3
        configuration.showsCursor = false
        configuration.pixelFormat = kCVPixelFormatType_32BGRA
        let stream = SCStream(filter: SCContentFilter(display: display, excludingWindows: []), configuration: configuration, delegate: self)
        do {
            try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        } catch {
            return
        }
        queue.async { self.frames = 0; self.windowStart = Date(); self.lastRate = nil }
        stream.startCapture { [weak self] error in
            if error != nil { DispatchQueue.main.async { self?.stream = nil } }
        }
        self.stream = stream
    }

    func stop() {
        stream?.stopCapture(completionHandler: nil)
        stream = nil
        displayID = nil
        queue.async { self.lastRate = nil }
    }

    /// New frames a second since the last look (nil: not counting yet).
    func framesPerSecond() -> Double? {
        guard stream != nil else { return nil }
        return queue.sync {
            let now = Date(), elapsed = now.timeIntervalSince(windowStart)
            if elapsed >= 0.5 {
                lastRate = Double(frames) / elapsed
                frames = 0
                windowStart = now
            }
            return lastRate
        }
    }

    // MARK: SCStreamOutput, SCStreamDelegate

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen,
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let raw = attachments.first?[.status] as? Int, SCFrameStatus(rawValue: raw) == .complete else { return }
        frames += 1
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            if self?.stream === stream { self?.stream = nil; self?.displayID = nil }
        }
    }
}
