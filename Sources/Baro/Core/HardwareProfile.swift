import Foundation
import IOKit

/// A group of CPU cores as the Mac itself names it ("Super", "Performance", "Efficiency"…).
struct CoreGroup: Equatable {
    let name: String
    let cores: Int
}

/// What this Mac has, read at launch. Nothing here is typed in by hand,
/// so a new Mac or a new chip fills it in by itself.
struct HardwareProfile {
    let modelName: String         // "MacBook Pro"
    let productName: String       // "MacBook Pro (16-inch, M5 Pro)"
    let modelIdentifier: String   // "Mac17,8"
    let chip: String              // "Apple M5 Pro"
    let coreGroups: [CoreGroup]   // in the Mac's own order: perflevel0 (fastest) first
    let groupOfCore: [Int]        // for each core in kernel order, its index in coreGroups
    let groupOfClusterType: [String: Int]   // cluster type ("P", "M"…) → index in coreGroups
    let logicalCPUs: Int
    let memoryBytes: UInt64
    let gpuCores: Int?

    /// "Apple M5 Pro · 18 cores · 48 GB"
    var summaryLine: String {
        [chip, "\(logicalCPUs) cores", Format.memorySize(memoryBytes)].joined(separator: " · ")
    }

    static func read() -> HardwareProfile {
        let identifier = Sysctl.string("hw.model") ?? "Mac"
        let product = deviceTreeString(path: "IODeviceTree:/product", key: "product-name") ?? identifier
        let model = product.components(separatedBy: " (").first ?? product
        let logical = Sysctl.int("hw.logicalcpu") ?? Sysctl.int("hw.ncpu") ?? 0

        var groups: [CoreGroup] = []
        for level in 0..<(Sysctl.int("hw.nperflevels") ?? 0) {
            let cores = Sysctl.int("hw.perflevel\(level).logicalcpu") ?? 0
            guard cores > 0 else { continue }
            let name = Sysctl.string("hw.perflevel\(level).name") ?? "Group \(level + 1)"
            groups.append(CoreGroup(name: name, cores: cores))
        }
        if groups.isEmpty {
            groups = [CoreGroup(name: "CPU", cores: logical)]
        }

        let memory = UInt64(max(0, Sysctl.int64("hw.memsize") ?? 0))
        let layout = CoreLayout.read(groups: groups, cores: logical)
        return HardwareProfile(
            modelName: model,
            productName: product,
            modelIdentifier: identifier,
            chip: Sysctl.string("machdep.cpu.brand_string") ?? "Apple silicon",
            coreGroups: groups,
            groupOfCore: layout.groupOfCore,
            groupOfClusterType: layout.groupOfClusterType,
            logicalCPUs: logical,
            memoryBytes: memory,
            gpuCores: GPUStats.coreCount()
        )
    }

    /// A text property of an IORegistry device-tree node (stored as NUL-terminated bytes).
    private static func deviceTreeString(path: String, key: String) -> String? {
        let entry = IORegistryEntryFromPath(kIOMainPortDefault, path)
        guard entry != 0 else { return nil }
        defer { IOObjectRelease(entry) }
        guard let value = IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() else { return nil }
        if let data = value as? Data {
            let text = String(decoding: data.prefix { $0 != 0 }, as: UTF8.self)
            return text.isEmpty ? nil : text
        }
        return value as? String
    }
}
