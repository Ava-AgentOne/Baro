import AppKit

/// One figure on the overlay, with how close it is to a limit (amber from 0.7, red from 0.9).
struct OverlayFigure {
    let text: String
    let alert: Double
}

/// One line of the overlay: a group's label, its figures, and this moment's value for its graph.
struct OverlayLine {
    let label: String
    let colour: NSColor          // the label's own colour, in Baro's colours
    let parts: [OverlayFigure]   // the list's form: "↓ 9.6 Mbit/s"
    let short: [OverlayFigure]   // the strip's and the graphs' form: "↓9.6M"
    let graphValue: Double?
    let graphFixed: Bool         // true: 0–1; false: scaled to the largest value shown (speeds)
}

/// Turns the modules' latest readings into the overlay's lines. It reads nothing itself: the
/// sampler reads the modules the overlay needs at its speed while it shows.
final class OverlayReadings {
    private let modules: [TelemetryModule]
    private let cpu: CPUModule?
    private let gpu: GPUModule?
    private let memory: MemoryModule?
    private let fans: FansModule?
    private let network: NetworkModule?
    private let devices: DevicesModule?
    private let battery: BatteryModule?
    /// The window server's frames a second (`WindowServerFrames`), nil when macOS doesn't say.
    var framesPerSecond: () -> Double? = { nil }
    private let clock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()

    init(modules: [TelemetryModule]) {
        self.modules = modules
        cpu = modules.lazy.compactMap { $0 as? CPUModule }.first
        gpu = modules.lazy.compactMap { $0 as? GPUModule }.first
        memory = modules.lazy.compactMap { $0 as? MemoryModule }.first
        fans = modules.lazy.compactMap { $0 as? FansModule }.first
        network = modules.lazy.compactMap { $0 as? NetworkModule }.first
        devices = modules.lazy.compactMap { $0 as? DevicesModule }.first
        battery = modules.lazy.compactMap { $0 as? BatteryModule }.first
    }

    /// The modules to read while these readings show.
    func modules(for readings: [OverlayReadingID]) -> [TelemetryModule] {
        let ids = Set(readings.compactMap(\.moduleID))
        return modules.filter { ids.contains($0.id) }
    }

    /// The lines for these readings, in their order; readings of one group in a row share a line.
    /// A reading with nothing to show (no controller connected) is left out.
    func lines(_ readings: [OverlayReadingID]) -> [OverlayLine] {
        var result: [OverlayLine] = []
        for reading in readings {
            guard let value = figures(reading) else { continue }
            if let last = result.last, last.label == reading.group {
                result[result.count - 1] = OverlayLine(label: last.label, colour: last.colour, parts: last.parts + value.parts,
                                                       short: last.short + value.short, graphValue: last.graphValue ?? value.graph,
                                                       graphFixed: last.graphValue == nil ? value.fixed : last.graphFixed)
            } else {
                result.append(OverlayLine(label: reading.group, colour: Self.colour(reading), parts: value.parts, short: value.short,
                                          graphValue: value.graph, graphFixed: value.fixed))
            }
        }
        return result
    }

    private static func colour(_ reading: OverlayReadingID) -> NSColor {
        switch reading {
        case .cpuUse, .cpuTemperature, .cpuSpeed, .network: return Palette.speedDown
        case .fps: return NSColor(hex: 0xffd60a)
        case .gpuUse, .gpuTemperature: return NSColor(hex: 0x3ddc97)
        case .memory: return NSColor(hex: 0xb48cff)
        case .fans: return Palette.speedUp
        case .controller, .battery: return NSColor(hex: 0x30d158)
        case .clock: return NSColor.white.withAlphaComponent(0.6)
        }
    }

    /// Temperatures warn like Baro's dots: amber from 80°, red from 95°.
    private static func heatAlert(_ celsius: Double) -> Double {
        [0, 0.75, 0.95][Heat.step(celsius)]
    }

    private func figures(_ reading: OverlayReadingID) -> (parts: [OverlayFigure], short: [OverlayFigure], graph: Double?, fixed: Bool)? {
        func one(_ text: String, alert: Double = 0, graph: Double? = nil, fixed: Bool = true)
            -> (parts: [OverlayFigure], short: [OverlayFigure], graph: Double?, fixed: Bool) {
            let figure = OverlayFigure(text: text, alert: alert)
            return ([figure], [figure], graph, fixed)
        }
        switch reading {
        case .fps:
            // The window server's frames a second (WindowServerFrames); "–" if macOS doesn't say.
            guard let rate = framesPerSecond() else { return one("–") }
            return one("\(Int(rate.rounded()))", graph: rate, fixed: false)
        case .cpuUse:
            guard let cpu else { return nil }
            return one(Format.percent(cpu.total), alert: cpu.total, graph: cpu.total)
        case .cpuTemperature:
            guard let cpu else { return nil }
            guard let celsius = cpu.temperature?.average else { return one("–") }
            return one(Format.celsius(celsius), alert: Self.heatAlert(celsius), graph: (celsius - 30) / 80)
        case .cpuSpeed:
            guard let cpu else { return nil }
            return one(cpu.speed.map(Format.gigahertz) ?? "–")
        case .gpuUse:
            guard let gpu else { return nil }
            return one(Format.percent(gpu.utilization), alert: gpu.utilization, graph: gpu.utilization)
        case .gpuTemperature:
            guard let gpu else { return nil }
            guard let celsius = gpu.temperature?.average else { return one("–") }
            return one(Format.celsius(celsius), alert: Self.heatAlert(celsius), graph: (celsius - 30) / 80)
        case .memory:
            guard let snapshot = memory?.snapshot, snapshot.total > 0 else { return nil }
            return one(Format.memory(snapshot.used), alert: snapshot.pressure, graph: Double(snapshot.used) / Double(snapshot.total))
        case .fans:
            guard let fans, fans.isAvailable else { return nil }
            if fans.isOff { return one("Off", graph: 0) }
            let figure = OverlayFigure(text: "\(Format.rpm(fans.averageSpeed)) rpm", alert: fans.share)
            return ([figure], [OverlayFigure(text: Format.rpm(fans.averageSpeed), alert: fans.share)], fans.share, true)
        case .network:
            guard let network else { return nil }
            return ([OverlayFigure(text: "↓ \(Format.networkRate(network.downRate))", alert: 0),
                     OverlayFigure(text: "↑ \(Format.networkRate(network.upRate))", alert: 0)],
                    [OverlayFigure(text: "↓\(Format.compactRate(network.downRate))", alert: 0),
                     OverlayFigure(text: "↑\(Format.compactRate(network.upRate))", alert: 0)],
                    network.downRate, false)
        case .controller:
            guard let pad = devices?.devices.first(where: { $0.kind == .controller }) else { return nil }
            return one(Format.percent(pad.level) + (pad.charging ? " ⚡︎" : ""), alert: pad.isLow ? 0.95 : 0, graph: pad.level)
        case .battery:
            guard let battery, battery.isAvailable, let reading = battery.reading else { return nil }
            let low = !reading.onPower && reading.level <= 0.2
            return one(Format.percent(reading.level) + (reading.charging ? " ⚡︎" : ""), alert: low ? 0.95 : 0, graph: reading.level)
        case .clock:
            return one(clock.string(from: Date()))
        }
    }
}
