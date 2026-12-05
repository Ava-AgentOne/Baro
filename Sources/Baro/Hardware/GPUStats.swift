import Foundation
import IOKit

struct GPUSnapshot {
    var utilization: Double   // 0...1
    var memoryInUse: UInt64   // bytes of shared memory the GPU is using
    var memorySetAside: UInt64  // bytes the GPU has reserved
}

/// GPU load from the graphics driver's own statistics (no admin rights needed).
final class GPUStats {
    private var service: io_service_t = 0

    init() {
        service = Self.findAccelerator()
    }

    deinit {
        if service != 0 { IOObjectRelease(service) }
    }

    func read() -> GPUSnapshot? {
        if service == 0 { service = Self.findAccelerator() }
        guard service != 0,
              let stats = IORegistryEntryCreateCFProperty(service, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? [String: Any] else { return nil }
        let utilization = (stats["Device Utilization %"] as? NSNumber)?.doubleValue ?? 0
        let memory = (stats["In use system memory"] as? NSNumber)?.uint64Value ?? 0
        let reserved = (stats["Alloc system memory"] as? NSNumber)?.uint64Value ?? 0
        return GPUSnapshot(utilization: min(100, max(0, utilization)) / 100, memoryInUse: memory, memorySetAside: reserved)
    }

    static func coreCount() -> Int? {
        let service = findAccelerator()
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        return (IORegistryEntryCreateCFProperty(service, "gpu-core-count" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? NSNumber)?.intValue
    }

    /// The first accelerator that publishes statistics. The caller owns the returned reference.
    private static func findAccelerator() -> io_service_t {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS else {
            return 0
        }
        defer { IOObjectRelease(iterator) }
        while true {
            let candidate = IOIteratorNext(iterator)
            if candidate == 0 { return 0 }
            if IORegistryEntryCreateCFProperty(candidate, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() != nil {
                return candidate
            }
            IOObjectRelease(candidate)
        }
    }
}
