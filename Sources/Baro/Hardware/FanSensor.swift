import Foundation

/// One fan: its speed in turns a minute (0 while it rests) and its own range.
struct FanReading {
    let rpm: Double
    let lowest: Double   // its slowest while turning
    let top: Double      // its fastest
}

/// The fans, from the SMC (2026-12-08): `FNum` says how many, `F<n>Ac` each one's speed, `F<n>Mn`
/// and `F<n>Mx` its lowest and top speed (floats). Read without admin rights. This MacBook Pro
/// (M5 Pro) has two: off in light use, else from 1,350 up to 5,349 and 5,777. Baro only reads
/// them; it never changes their speed.
final class FanSensor {
    private let smc: SMC
    /// Each fan's key number and range, read once: the range never changes.
    private let fans: [(key: Int, lowest: Double, top: Double)]

    init() {
        let smc = SMC()
        self.smc = smc
        guard smc.isOpen, let count = smc.read("FNum"), count >= 1, count <= 8 else {
            fans = []
            return
        }
        fans = (0..<Int(count)).compactMap { key in
            guard let top = smc.read("F\(key)Mx"), top > 0, top < 20_000 else { return nil }
            let lowest = smc.read("F\(key)Mn").flatMap { $0 >= 0 && $0 < top ? $0 : nil } ?? 0
            return (key, lowest, top)
        }
    }

    var count: Int { fans.count }

    /// Each fan's speed now: one read per fan (about 0.02 ms of processor time each).
    func read() -> [FanReading]? {
        guard !fans.isEmpty else { return nil }
        var result: [FanReading] = []
        for fan in fans {
            guard let rpm = smc.read("F\(fan.key)Ac"), rpm >= 0, rpm < 20_000 else { return nil }
            result.append(FanReading(rpm: rpm < 1 ? 0 : rpm, lowest: fan.lowest, top: fan.top))
        }
        return result
    }
}
