import Foundation
import IOKit

/// Which core group each CPU core belongs to, read from the device tree.
///
/// The kernel numbers cores cluster by cluster (on M5 Pro: 0–11 are the two "Performance"
/// clusters, 12–17 the "Super" cluster). The device tree tags each core with a cluster type
/// ("P", "M", "E"…), and sysctl names the groups ("Super", "Performance"…), fastest first.
enum CoreLayout {
    struct Map {
        let groupOfCore: [Int]                 // for each core in kernel order, its group
        let groupOfClusterType: [String: Int]  // "P" → 0 ("Super"), "M" → 1 ("Performance")…
    }

    /// Which group every core, and every cluster type, belongs to.
    static func read(groups: [CoreGroup], cores: Int) -> Map {
        var typeOfCore: [Int: String] = [:]
        let root = IORegistryEntryFromPath(kIOMainPortDefault, "IODeviceTree:/cpus")
        if root != 0 {
            defer { IOObjectRelease(root) }
            var iterator: io_iterator_t = 0
            if IORegistryEntryGetChildIterator(root, "IODeviceTree", &iterator) == KERN_SUCCESS {
                defer { IOObjectRelease(iterator) }
                while case let child = IOIteratorNext(iterator), child != 0 {
                    defer { IOObjectRelease(child) }
                    if let id = number(child, "logical-cpu-id"), let type = text(child, "cluster-type") {
                        typeOfCore[id] = type
                    }
                }
            }
        }
        guard !typeOfCore.isEmpty, groups.count > 1 else {
            let types = Set(typeOfCore.values)
            return Map(groupOfCore: [Int](repeating: 0, count: cores),
                       groupOfClusterType: Dictionary(uniqueKeysWithValues: types.map { ($0, 0) }))
        }

        // Fastest cluster type first: P, then M, then E, then any new letter.
        let rank = ["P": 0, "M": 1, "E": 2]
        let types = Set(typeOfCore.values).sorted { (rank[$0] ?? 9, $0) < (rank[$1] ?? 9, $1) }
        var count: [String: Int] = [:]
        for type in typeOfCore.values { count[type, default: 0] += 1 }

        var groupOfType: [String: Int] = [:]
        if types.count == groups.count, zip(types, groups).allSatisfy({ count[$0.0] == $0.1.cores }) {
            for (index, type) in types.enumerated() { groupOfType[type] = index }
        } else {
            // The order guess failed: match by core count instead.
            var used = Set<Int>()
            for type in types {
                if let index = groups.indices.first(where: { !used.contains($0) && groups[$0].cores == count[type] }) {
                    groupOfType[type] = index
                    used.insert(index)
                }
            }
        }
        return Map(groupOfCore: (0..<cores).map { core in typeOfCore[core].flatMap { groupOfType[$0] } ?? 0 },
                   groupOfClusterType: groupOfType)
    }

    private static func number(_ entry: io_registry_entry_t, _ key: String) -> Int? {
        let value = IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        if let number = value as? NSNumber { return number.intValue }
        if let data = value as? Data, data.count >= 4 {
            return Int(data.prefix(4).enumerated().reduce(UInt32(0)) { $0 | UInt32($1.element) << (8 * UInt32($1.offset)) })
        }
        return nil
    }

    private static func text(_ entry: io_registry_entry_t, _ key: String) -> String? {
        let value = IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        if let data = value as? Data {
            let text = String(decoding: data.prefix { $0 != 0 }, as: UTF8.self)
            return text.isEmpty ? nil : text
        }
        return value as? String
    }
}
