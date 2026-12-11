import AppKit

/// How much a module should read on this tick.
enum SampleLevel: Int, Comparable {
    case icon = 0    // menu closed: only what the menu bar icon shows
    case menu = 1    // menu open: everything its row shows
    case panel = 2   // its detail panel is open (Phase 3)

    static func < (a: SampleLevel, b: SampleLevel) -> Bool { a.rawValue < b.rawValue }
}

/// What one menu row shows right now.
struct RowSummary {
    var value: String       // "12%"
    var detail: String      // "User 3% · System 2%"
    var fraction: Double    // 0...1, length of the row's bar
    var alert: Double       // 0...1, picks the bar colour (amber from 0.7, red from 0.9)
    /// In place of the module's icon (the battery's shows its charge, and a bolt while charging).
    var icon: RowIcon?
    /// In place of the blue icon and the bar's colour by `alert` (the battery's follow its state).
    var iconColor: NSColor?
    var barColor: NSColor?

    init(value: String, detail: String, fraction: Double, alert: Double? = nil) {
        self.value = value
        self.detail = detail
        self.fraction = fraction
        self.alert = alert ?? fraction
    }
}

/// The small picture beside a row's name in the menu.
enum RowIcon {
    /// One of Apple's built-in symbols (SF Symbols), e.g. "cpu".
    case symbol(String)
    /// One Baro draws itself, for something Apple has no symbol for (see `DrawnIcon`).
    case drawn(DrawnIcon)
}

/// One reading in the menu: CPU, RAM, SSD, GPU, and later Network, Battery, Fans, Power…
///
/// Adding a reading = one new type that conforms to this, plus one line in `ModuleRegistry`.
/// A module never knows about another module.
protocol TelemetryModule: AnyObject {
    var id: String { get }
    var title: String { get }
    /// The small picture beside the name in the menu (see `RowIcon`). nil leaves the space empty.
    var rowIcon: RowIcon? { get }
    /// False hides the row, e.g. a battery module on a Mac Studio.
    var isAvailable: Bool { get }
    /// False hides the row for now, looked at each time the menu opens (Devices, 2026-12-10: none
    /// connected). `isAvailable` is for good.
    var isShown: Bool { get }
    /// Seconds between reads while the menu is open. Slow-changing readings use more.
    var menuInterval: TimeInterval { get }
    func sample(_ level: SampleLevel)
    var row: RowSummary { get }
    /// Seconds between light reads while the menu is closed (e.g. RAM keeps a 10-minute
    /// pressure history). nil: not read at all while closed.
    var backgroundInterval: TimeInterval? { get }
    /// The side panel shown when the mouse rests on the row; nil shows a placeholder.
    func makePanelView() -> NSView?
}

extension TelemetryModule {
    var rowIcon: RowIcon? { nil }
    var isShown: Bool { true }
    var backgroundInterval: TimeInterval? { nil }
    func makePanelView() -> NSView? { nil }
}
