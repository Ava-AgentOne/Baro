import Foundation

struct DiskSnapshot {
    var name: String
    var total: Int64
    var free: Int64        // empty space right now
    var purgeable: Int64   // space macOS can clear when needed (caches, iCloud copies…)
    var used: Int64        // everything else
}

enum DiskSpace {
    /// The startup disk. On APFS the volumes share one container, so "/" reports the whole SSD.
    static func read(path: String = "/") -> DiskSnapshot? {
        let keys: Set<URLResourceKey> = [
            .volumeNameKey,
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
        ]
        guard let values = try? URL(fileURLWithPath: path).resourceValues(forKeys: keys),
              let total = values.volumeTotalCapacity, total > 0 else { return nil }
        let free = Int64(values.volumeAvailableCapacity ?? 0)
        let important = values.volumeAvailableCapacityForImportantUsage ?? free
        return DiskSnapshot(
            name: values.volumeName ?? "Macintosh HD",
            total: Int64(total),
            free: free,
            purgeable: max(0, important - free),
            used: max(0, Int64(total) - max(important, free))
        )
    }
}
