import Foundation

/// The game overlay's FPS since 2026-12-11 (on request: "iStat's way"). How many frames macOS's
/// window server draws each second: the figure behind iStat Menus' "Frames Per Second" and, by
/// all accounts, Quartz Debug's frame meter. It comes from `CGSGetPerformanceData`, a hidden
/// CoreGraphics function: no header, so it is found by name (dlsym), as Baro does with other
/// hidden functions, and FPS shows "–" if a macOS update takes it away.
///
/// Checked on macOS 27 (M5 Pro): a plain app, no admin rights and no permission; four 4-byte
/// floats, the first the frame rate (the others unexplained: about 15 million, about 1,350, and
/// 0.5–3 on the desktop); 4 µs of processor time a call. In a game test it stayed within about half
/// a frame a second of Apple's own counter (CLAUDE.md, "Hardware facts" › Frame rate). Until then FPS
/// counted the screen's new pictures through screen capture (ScreenCaptureKit), which needed Screen
/// Recording and cost about 1.5% of one core; that way was removed the same day, on request.
enum WindowServerFrames {
    private typealias ConnectionFunction = @convention(c) () -> Int32
    private typealias PerformanceFunction = @convention(c) (Int32, UnsafeMutablePointer<Float>, UnsafeMutablePointer<Float>,
                                                            UnsafeMutablePointer<Float>, UnsafeMutablePointer<Float>) -> Int32

    /// Baro's connection to the window server and the function, looked up once.
    private static let functions: (connection: Int32, performance: PerformanceFunction)? = {
        let anywhere = UnsafeMutableRawPointer(bitPattern: -2)  // RTLD_DEFAULT
        guard let connection = dlsym(anywhere, "_CGSDefaultConnection") ?? dlsym(anywhere, "CGSMainConnectionID"),
              let performance = dlsym(anywhere, "CGSGetPerformanceData") else { return nil }
        return (unsafeBitCast(connection, to: ConnectionFunction.self)(), unsafeBitCast(performance, to: PerformanceFunction.self))
    }()

    /// Frames a second, or nil when macOS doesn't say.
    static func framesPerSecond() -> Double? {
        guard let functions else { return nil }
        var rate: Float = 0, second: Float = 0, third: Float = 0, fourth: Float = 0
        guard functions.performance(functions.connection, &rate, &second, &third, &fourth) == 0,
              rate.isFinite, rate >= 0, rate < 1000 else { return nil }
        return Double(rate)
    }
}
