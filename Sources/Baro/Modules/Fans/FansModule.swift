import AppKit

/// The fans: their speed, or "Off" while they rest, the speed over time, and the temperatures that
/// drive them. Hidden on a Mac without fans. Added 2026-12-08 (pictures: Design/fans), above
/// Battery in the menu, as he asked when he approved the picture. Baro only reads the fans.
final class FansModule: TelemetryModule {
    let id = "fans"
    let title = "Fans"
    let rowIcon: RowIcon? = .symbol("fan")
    let isAvailable: Bool
    let menuInterval: TimeInterval = 1
    /// With the menu closed, a reading every 4 s for the graph (two values on this Mac).
    let backgroundInterval: TimeInterval? = 4

    private let sensor = FanSensor()
    private let temperatures: Temperatures?
    private(set) var fans: [FanReading] = []
    /// The fans' average speed for the panel's graph, up to a day, saved across restarts.
    var graph = HistoryStore.shared.series("fans", channels: 1)
    private var showingSample = false
    private var sampleHeat: (cpu: TemperatureReading, gpu: TemperatureReading)?

    init(temperatures: Temperatures?) {
        self.temperatures = temperatures
        isAvailable = sensor.count > 0
        fans = sensor.read() ?? []
    }

    func sample(_ level: SampleLevel) {
        guard isAvailable, !showingSample, let reading = sensor.read() else { return }
        fans = reading
        graph.add([averageSpeed])
    }

    var fanCount: Int { max(sensor.count, fans.count) }
    var countText: String { fanCount == 1 ? "1 fan" : "\(fanCount) fans" }

    var averageSpeed: Double { average(fans.map(\.rpm)) }
    private var averageTop: Double { average(fans.map(\.top)) }
    var isOff: Bool { fans.allSatisfy { $0.rpm == 0 } }
    /// How close the fans are to their top speed, 0–1 (the bar and the dial).
    var share: Double { averageTop > 0 ? min(1, averageSpeed / averageTop) : 0 }
    /// Turning, but near their slowest. Within 10%: here one fan rests at about 1,460 against a
    /// lowest of 1,350.
    var atLowest: Bool { !isOff && averageSpeed <= average(fans.map(\.lowest)) * 1.1 }
    /// The graph's scale: the fastest any fan can turn.
    var topSpeed: Double { fans.map(\.top).max() ?? 0 }

    private func average(_ values: [Double]) -> Double {
        values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
    }

    var row: RowSummary {
        guard !fans.isEmpty else { return RowSummary(value: "–", detail: countText, fraction: 0) }
        if isOff { return RowSummary(value: "Off", detail: "\(countText) · resting, the Mac is cool", fraction: 0) }
        let detail = atLowest ? "\(countText) · \(fanCount == 1 ? "its" : "their") lowest speed"
                              : "\(countText) · \(Format.percent(share)) of top speed"
        return RowSummary(value: "\(Format.rpm(averageSpeed)) rpm", detail: detail, fraction: share)
    }

    /// The CPU's and GPU's temperatures as their own rows last read them: nothing is read here.
    var cpuTemperature: TemperatureReading? { sampleHeat?.cpu ?? temperatures?.current(.cpu) }
    var gpuTemperature: TemperatureReading? { sampleHeat?.gpu ?? temperatures?.current(.gpu) }

    func makePanelView() -> NSView? {
        FansPanelView(module: self)
    }
}

extension FansModule {
    /// `--render` only: made-up fans and history (the pictures are published), kept from then on.
    func showSample(_ fans: [FanReading], graph: GraphSeries,
                    temperatures: (cpu: TemperatureReading, gpu: TemperatureReading)? = nil) {
        showingSample = true
        self.fans = fans
        self.graph = graph
        sampleHeat = temperatures
    }
}
