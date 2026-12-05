import Foundation
import IOKit

/// The SSD's own health report (NVMe SMART log), read through Apple's NVMe SMART interface
/// (IOKit/storage/nvme/NVMeSMARTLibExternal.h). No admin rights needed for the internal SSD.
struct SSDHealthReport {
    let health: Int            // 100 − "percentage used" (the wear the SSD reports)
    let availableSpare: Int    // % of spare blocks left
    let criticalWarning: Bool  // any warning flag set by the drive
    let bytesWritten: Double
    let bytesRead: Double
    let powerOnHours: UInt64
    let mediaErrors: UInt64
}

enum SSDHealth {
    private struct Interface {   // IONVMeSMARTInterface: IUnknown's 4 pointers, version, revision, functions
        var reserved: UnsafeMutableRawPointer?
        var queryInterface: UnsafeMutableRawPointer?
        var addRef: UnsafeMutableRawPointer?
        var release: (@convention(c) (UnsafeMutableRawPointer?) -> UInt32)?
        var version: UInt16
        var revision: UInt16
        var readData: (@convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> IOReturn)?
    }

    /// Reads the report of the internal SSD (the first SMART-capable NVMe drive otherwise).
    static func read() -> SSDHealthReport? {
        let service = drive()
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        let userClient = CFUUIDGetConstantUUIDWithBytes(nil, 0xAA, 0x0F, 0xA6, 0xF9, 0xC2, 0xD6, 0x45, 0x7F,
                                                        0xB1, 0x0B, 0x59, 0xA1, 0x32, 0x53, 0x29, 0x2F)
        let plugInInterface = CFUUIDGetConstantUUIDWithBytes(nil, 0xC2, 0x44, 0xE8, 0x58, 0x10, 0x9C, 0x11, 0xD4,
                                                             0x91, 0xD4, 0x00, 0x50, 0xE4, 0xC6, 0x42, 0x6F)
        let smartInterface = CFUUIDGetConstantUUIDWithBytes(nil, 0xCC, 0xD1, 0xDB, 0x19, 0xFD, 0x9A, 0x4D, 0xAF,
                                                            0xBF, 0x95, 0x12, 0x45, 0x4B, 0x23, 0x0A, 0xB6)
        guard MemoryLayout<Interface>.offset(of: \Interface.readData) == 40 else { return nil }

        var plugIn: UnsafeMutablePointer<UnsafeMutablePointer<IOCFPlugInInterface>?>?
        var score: Int32 = 0
        guard IOCreatePlugInInterfaceForService(service, userClient, plugInInterface, &plugIn, &score) == KERN_SUCCESS,
              let plugIn, let plugInTable = plugIn.pointee?.pointee else { return nil }
        defer { IODestroyPlugInInterface(plugIn) }

        var handle: UnsafeMutableRawPointer?
        guard plugInTable.QueryInterface(plugIn, CFUUIDGetUUIDBytes(smartInterface), &handle) == 0, let handle else { return nil }
        let table = handle.load(as: UnsafeMutablePointer<Interface>.self)
        defer { _ = table.pointee.release?(handle) }

        var log = [UInt8](repeating: 0, count: 512)
        let status = log.withUnsafeMutableBytes { table.pointee.readData?(handle, $0.baseAddress) ?? kIOReturnUnsupported }
        guard status == kIOReturnSuccess else { return nil }

        // NVMe SMART log layout: byte 0 warnings, 3 spare %, 5 percentage used; 16-byte counters
        // from byte 32 (data units of 512,000 bytes read and written, power-on hours, errors).
        func counter(_ offset: Int) -> UInt64 {
            log.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: UInt64.self) }
        }
        return SSDHealthReport(
            health: max(0, 100 - Int(log[5])),
            availableSpare: Int(log[3]),
            criticalWarning: log[0] != 0,
            bytesWritten: Double(counter(48)) * 512_000,
            bytesRead: Double(counter(32)) * 512_000,
            powerOnHours: counter(128),
            mediaErrors: counter(160)
        )
    }

    /// The drive to ask: a block device that says it is SMART-capable, the internal one first.
    private static func drive() -> io_service_t {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDevice"), &iterator) == KERN_SUCCESS else {
            return 0
        }
        defer { IOObjectRelease(iterator) }
        var fallback: io_service_t = 0
        while case let service = IOIteratorNext(iterator), service != 0 {
            let capable = IORegistryEntryCreateCFProperty(service, "NVMe SMART Capable" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? Bool ?? false
            guard capable else { IOObjectRelease(service); continue }
            let traits = IORegistryEntryCreateCFProperty(service, "Protocol Characteristics" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? [String: Any]
            if (traits?["Physical Interconnect Location"] as? String) == "Internal" {
                if fallback != 0 { IOObjectRelease(fallback) }
                return service
            }
            if fallback == 0 { fallback = service } else { IOObjectRelease(service) }
        }
        return fallback
    }
}
