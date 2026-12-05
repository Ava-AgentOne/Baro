import Foundation
import IOKit

/// Bytes read and written by each storage driver since it started, keyed by the driver's
/// registry ID. Rates come from the difference between two reads, driver by driver: a disk
/// ejected in between (a USB stick, a mounted disk image) takes its bytes out of a plain
/// sum, which then went down and showed as an enormous false speed (found 2026-12-05).
enum DiskActivity {
    typealias Counters = [UInt64: (read: UInt64, written: UInt64)]

    /// The Mac's own SSD only (asked for 2026-12-05): USB drives and opened disk images are
    /// left out, so the SSD panel shows the SSD. If no driver looks like a built-in SSD (an
    /// unusual Mac), every disk counts rather than none.
    static func counters() -> Counters? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDriver"), &iterator) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iterator) }
        var internalSSD: Counters = [:], every: Counters = [:]
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            var id: UInt64 = 0
            guard IORegistryEntryGetRegistryEntryID(service, &id) == KERN_SUCCESS,
                  let stats = IORegistryEntryCreateCFProperty(service, "Statistics" as CFString, kCFAllocatorDefault, 0)?
                    .takeRetainedValue() as? [String: Any] else { continue }
            let counters = ((stats["Bytes (Read)"] as? NSNumber)?.uint64Value ?? 0,
                            (stats["Bytes (Write)"] as? NSNumber)?.uint64Value ?? 0)
            every[id] = counters
            if isInternalSSD(service) { internalSSD[id] = counters }
        }
        let result = internalSSD.isEmpty ? every : internalSSD
        return result.isEmpty ? nil : result
    }

    /// Built in ("Internal") and solid state. On an M5 Pro the SD card slot is built in too but
    /// names no medium type, and an opened disk image is solid state but sits in a "File".
    private static func isInternalSSD(_ driver: io_service_t) -> Bool {
        func trait(_ group: String, _ key: String) -> String? {
            let options = IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)
            let traits = IORegistryEntrySearchCFProperty(driver, kIOServicePlane, group as CFString, kCFAllocatorDefault, options)
            return (traits as? [String: Any])?[key] as? String
        }
        return trait("Protocol Characteristics", "Physical Interconnect Location") == "Internal"
            && trait("Device Characteristics", "Medium Type") == "Solid State"
    }

    /// Bytes read and written between two readings, over the drivers present in both
    /// (a driver whose counters went back is left out, as if it were new).
    static func change(from old: Counters, to new: Counters) -> (read: UInt64, written: UInt64) {
        var read: UInt64 = 0, written: UInt64 = 0
        for (id, now) in new {
            guard let before = old[id], now.read >= before.read, now.written >= before.written else { continue }
            read &+= now.read - before.read
            written &+= now.written - before.written
        }
        return (read, written)
    }
}

/// The load averages and when the Mac started.
enum SystemLoad {
    /// 1, 5 and 15-minute load averages (how many cores' worth of work was waiting or running).
    static func averages() -> [Double] {
        var loads = [Double](repeating: 0, count: 3)
        return getloadavg(&loads, 3) == 3 ? loads : []
    }

    static func bootTime() -> Date? {
        var time = timeval()
        var size = MemoryLayout<timeval>.size
        guard sysctlbyname("kern.boottime", &time, &size, nil, 0) == 0, time.tv_sec > 0 else { return nil }
        return Date(timeIntervalSince1970: Double(time.tv_sec) + Double(time.tv_usec) / 1_000_000)
    }
}
