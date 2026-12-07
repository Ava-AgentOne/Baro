import AppKit

/// A MacBook's battery: the charge and what it is doing, the charge over time, where the power
/// goes, health, and the apps using the most energy. Hidden on a Mac without a battery. Added
/// 2026-12-07 (pictures: Design/battery). The icon and the bar take the state's colour, as he
/// asked when he approved the picture: green on the charger, blue on battery, red from 20% down.
final class BatteryModule: TelemetryModule {
    let id = "battery"
    let title = "Battery"
    let rowIcon: RowIcon? = .symbol("battery.100percent")
    let isAvailable: Bool
    let menuInterval: TimeInterval = 2
    /// With the menu closed, the charge every 15 s for the graph (one cheap value).
    let backgroundInterval: TimeInterval? = 15

    private(set) var reading: BatteryReading?
    private(set) var temperature: TemperatureReading?
    /// The charge for the panel's graph, up to a day, saved across restarts.
    var graph = HistoryStore.shared.series("battery", channels: 1)
    /// The apps using the most energy; read only while the panel is open.
    let energy = EnergyList()
    var onDetailsUpdated: (() -> Void)?

    private let temperatures: Temperatures?
    private var lastTemperatureRead: Date?

    init(temperatures: Temperatures?) {
        self.temperatures = temperatures
        reading = BatterySensor.read()
        isAvailable = reading != nil
    }

    func sample(_ level: SampleLevel) {
        guard isAvailable else { return }
        if level == .icon {
            if let charge = BatterySensor.level() { graph.add([charge]) }
            return
        }
        reading = BatterySensor.read() ?? reading
        if let reading { graph.add([reading.level]) }
        if level == .panel {
            if lastTemperatureRead.map({ Date().timeIntervalSince($0) >= 4.9 }) ?? true {
                temperature = temperatures?.read(.battery)
                lastTemperatureRead = Date()
            }
            energy.refresh { [weak self] in self?.onDetailsUpdated?() }
        }
    }

    /// Green on the charger, red from 20% down on battery, blue otherwise.
    var stateColor: NSColor {
        guard let reading else { return Palette.accent }
        if reading.onPower { return Palette.charging }
        return reading.level <= 0.2 ? Palette.red : Palette.accent
    }

    /// "Charging", "Charged", "Not charging" (plugged in but held, as macOS does to spare the
    /// battery) or "On battery".
    var state: String {
        guard let reading else { return "–" }
        if reading.onPower {
            if reading.charging { return "Charging" }
            return reading.full ? "Charged" : "Not charging"
        }
        return "On battery"
    }

    /// "2:59 to full", "4:35 left", or nothing while macOS is still working it out.
    var timeText: String? {
        guard let reading else { return nil }
        if reading.onPower {
            return reading.charging ? reading.minutesToFull.map { "\(Self.clock($0)) to full" } : nil
        }
        return reading.minutesToEmpty.map { "\(Self.clock($0)) left" }
    }

    /// The battery symbol for the charge, with a bolt while charging.
    var symbol: String {
        guard let reading else { return "battery.100percent" }
        if reading.charging { return "battery.100percent.bolt" }
        switch reading.level {
        case 0.875...: return "battery.100percent"
        case 0.625...: return "battery.75percent"
        case 0.375...: return "battery.50percent"
        case 0.125...: return "battery.25percent"
        default: return "battery.0percent"
        }
    }

    var row: RowSummary {
        guard let reading else { return RowSummary(value: "–", detail: "Reading…", fraction: 0) }
        var summary = RowSummary(value: Format.percent(reading.level),
                                 detail: [state, timeText].compactMap { $0 }.joined(separator: " · "),
                                 fraction: reading.level)
        summary.icon = .symbol(symbol)
        summary.iconColor = stateColor
        summary.barColor = stateColor
        return summary
    }

    func makePanelView() -> NSView? {
        BatteryPanelView(module: self)
    }

    static func clock(_ minutes: Int) -> String {
        String(format: "%d:%02d", minutes / 60, minutes % 60)
    }
}

extension BatteryModule {
    /// `--render` only: made-up readings in place of this Mac's.
    func showSample(_ reading: BatteryReading, temperature: TemperatureReading, graph: GraphSeries, apps: [AppUsage]) {
        self.reading = reading
        self.temperature = temperature
        self.graph = graph
        energy.showSample(apps)
    }
}
