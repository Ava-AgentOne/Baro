import Foundation

/// The latest readings, oldest first, never more than `capacity`, each with the time it was
/// taken (a panel's graph shows it when the pointer rests on a point, since 2026-12-07).
struct History {
    let capacity: Int
    private(set) var values: [Double] = []
    private(set) var times: [Date] = []

    init(capacity: Int) {
        self.capacity = capacity
    }

    mutating func append(_ value: Double, at time: Date = Date()) {
        values.append(value)
        times.append(time)
        if values.count > capacity {
            values.removeFirst(values.count - capacity)
            times.removeFirst(times.count - capacity)
        }
    }
}
