import Foundation

/// How far back the panels' graphs look: the switch on every graph but the SSD's (asked for
/// 2026-12-07). One choice serves every graph, kept in `graphRange`.
enum GraphRange: Int, CaseIterable {
    case fiveMinutes = 0, hour, twelveHours, day

    var seconds: TimeInterval { [300, 3600, 43_200, 86_400][rawValue] }
    /// Each range shows 60 readings, every 5 s, 1 min, 12 min or 24 min, each the average of the
    /// readings taken in its time.
    var step: TimeInterval { seconds / 60 }
    var label: String { ["5m", "1h", "12h", "1d"][rawValue] }

    static var current: GraphRange {
        get { GraphRange(rawValue: UserDefaults.standard.integer(forKey: Settings.Key.graphRange)) ?? .fiveMinutes }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: Settings.Key.graphRange) }
    }
}

/// The moment the graphs end at: now, or (`--render` only) a fixed time, so made-up readings line
/// up with the made-up clock in the README's pictures.
enum GraphClock {
    static var fixed: Date?
    static func now() -> Date { fixed ?? Date() }
}

/// One graph's readings for every range, each at its range's step, kept for a day and saved
/// across restarts (`HistoryStore`). A graph with two lines (user and system, download and
/// upload) keeps them together as channels, so they share their times.
final class GraphSeries: Codable {
    struct Point: Codable {
        let time: Date        // the end of its step (the newest, still filling: now)
        let values: [Double]
    }

    /// The step being filled for one range: its number and the readings so far.
    private struct Bucket: Codable {
        var index: Int64
        var sums: [Double]
        var count: Int
    }

    let channels: Int
    private var points: [[Point]]
    private var open: [Bucket?]
    /// Made-up readings (`sample`) take no live ones, which would push them out.
    private var frozen = false

    private enum CodingKeys: String, CodingKey { case channels, points, open }

    init(channels: Int) {
        self.channels = channels
        points = Array(repeating: [], count: GraphRange.allCases.count)
        open = Array(repeating: nil, count: GraphRange.allCases.count)
    }

    func add(_ values: [Double], at time: Date = Date()) {
        guard !frozen, values.count == channels, points.count == GraphRange.allCases.count else { return }
        for range in GraphRange.allCases {
            let slot = range.rawValue
            let index = Int64(floor(time.timeIntervalSince1970 / range.step))
            if var bucket = open[slot], bucket.index == index {
                for channel in 0..<channels { bucket.sums[channel] += values[channel] }
                bucket.count += 1
                open[slot] = bucket
            } else {
                if let bucket = open[slot] {
                    points[slot].append(Point(time: Self.end(of: bucket.index, range),
                                              values: bucket.sums.map { $0 / Double(bucket.count) }))
                }
                open[slot] = Bucket(index: index, sums: values, count: 1)
            }
            let oldest = time.addingTimeInterval(-range.seconds - range.step)
            if let first = points[slot].first, first.time < oldest {
                points[slot].removeAll { $0.time < oldest }
            }
        }
    }

    /// The readings a graph shows for `range`, oldest first: the finished steps within it, then
    /// the one still filling, placed at `now` so the newest reading shows at once.
    func shown(_ range: GraphRange, now: Date = Date()) -> [Point] {
        let slot = range.rawValue
        guard slot < points.count else { return [] }
        let start = now.addingTimeInterval(-range.seconds)
        var list = points[slot].filter { $0.time > start && $0.time <= now }
        if let bucket = open[slot], bucket.count > 0 {
            let end = Self.end(of: bucket.index, range)
            if end > start {
                list.append(Point(time: min(now, end), values: bucket.sums.map { $0 / Double(bucket.count) }))
            }
        }
        return list
    }

    /// `--render` only: made-up readings for every range, ending at `end`.
    static func sample(channels: Int, end: Date, _ value: (_ fraction: Double, _ channel: Int) -> Double?) -> GraphSeries {
        let series = GraphSeries(channels: channels)
        series.frozen = true
        for range in GraphRange.allCases {
            let count = 60
            for index in 0..<count {
                let fraction = Double(index) / Double(count - 1)
                let values = (0..<channels).map { value(fraction, $0) }
                guard values.allSatisfy({ $0 != nil }) else { continue }   // nil: asleep
                let time = end.addingTimeInterval(-Double(count - 1 - index) * range.step)
                series.points[range.rawValue].append(Point(time: time, values: values.map { $0 ?? 0 }))
            }
        }
        return series
    }

    private static func end(of index: Int64, _ range: GraphRange) -> Date {
        Date(timeIntervalSince1970: Double(index + 1) * range.step)
    }
}

/// Saves every graph's day of readings, so a restart or an update doesn't empty the graphs:
/// `~/Library/Application Support/<bundle id>/graphs.json`, every 5 minutes and when Baro quits.
/// Only the running app saves (`startSaving`); `--render` and `--selftest` never write it.
final class HistoryStore {
    static let shared = HistoryStore()
    private var all: [String: GraphSeries] = [:]
    private var timer: Timer?
    private let file: URL

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        file = support.appendingPathComponent(Bundle.main.bundleIdentifier ?? "com.avaagentone.baro", isDirectory: true)
            .appendingPathComponent("graphs.json")
        if let data = try? Data(contentsOf: file),
           let saved = try? JSONDecoder().decode([String: GraphSeries].self, from: data) {
            // Device batteries had a graph each for a day before release (2026-12-10); not kept now.
            all = saved.filter { !$0.key.hasPrefix("device ") }
        }
    }

    /// A graph's readings by name: the saved ones if their shape still fits, else a new series.
    func series(_ name: String, channels: Int) -> GraphSeries {
        if let saved = all[name], saved.channels == channels { return saved }
        let series = GraphSeries(channels: channels)
        all[name] = series
        return series
    }

    func startSaving() {
        let timer = Timer(timeInterval: 300, repeats: true) { [weak self] _ in self?.save() }
        timer.tolerance = 30
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func save() {
        guard timer != nil, let data = try? JSONEncoder().encode(all) else { return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
    }
}
