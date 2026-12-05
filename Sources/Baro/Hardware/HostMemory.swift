import Darwin

enum PressureState: String {
    case normal = "Normal"
    case warning = "Warning"
    case critical = "Critical"
}

/// Memory split the way Activity Monitor splits it.
struct MemorySnapshot {
    var total: UInt64
    var app: UInt64          // anonymous memory minus purgeable
    var wired: UInt64
    var compressed: UInt64   // space the compressor occupies
    var cachedFiles: UInt64  // file-backed plus purgeable: macOS hands this back when needed
    var pressure: Double     // 0...1
    var pressureState: PressureState
    var swapUsed: UInt64
    var swapTotal: UInt64

    var used: UInt64 { app + wired + compressed }
    var free: UInt64 { total > used ? total - used : 0 }
}

enum HostMemory {
    static let pageSize = UInt64(max(4096, Sysctl.int64("hw.pagesize") ?? 16384))

    /// Just the pressure (one sysctl): cheap enough to keep a history with the menu closed.
    static func pressure() -> Double? {
        guard let available = Sysctl.int("kern.memorystatus_level") else { return nil }
        return Double(min(100, max(0, 100 - available))) / 100
    }

    static func read(total: UInt64) -> MemorySnapshot? {
        var stats = vm_statistics64_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(HostCPU.host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }

        let page = pageSize
        let anonymous = UInt64(stats.internal_page_count) * page
        let purgeable = UInt64(stats.purgeable_count) * page

        // kern.memorystatus_level is the share of memory still available, so pressure is the rest.
        let available = Sysctl.int("kern.memorystatus_level") ?? 100
        let state: PressureState
        switch Sysctl.int("kern.memorystatus_vm_pressure_level") ?? 1 {
        case 4: state = .critical
        case 2: state = .warning
        default: state = .normal
        }
        let swap = Sysctl.swapUsage()

        return MemorySnapshot(
            total: total,
            app: anonymous > purgeable ? anonymous - purgeable : 0,
            wired: UInt64(stats.wire_count) * page,
            compressed: UInt64(stats.compressor_page_count) * page,
            cachedFiles: UInt64(stats.external_page_count) * page + purgeable,
            pressure: Double(min(100, max(0, 100 - available))) / 100,
            pressureState: state,
            swapUsed: swap?.xsu_used ?? 0,
            swapTotal: swap?.xsu_total ?? 0
        )
    }
}
