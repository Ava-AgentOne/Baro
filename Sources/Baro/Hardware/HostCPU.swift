import Darwin

/// Tick counters for one CPU core. They only mean something as the difference between two reads,
/// and they are 32 bits wide, so differences use wrapping subtraction.
struct CoreTicks {
    var user: UInt32
    var system: UInt32
    var idle: UInt32
    var nice: UInt32
}

enum HostCPU {
    /// One host port for the app's lifetime (each `mach_host_self()` call adds a reference).
    static let host = mach_host_self()

    /// Per-core counters in the kernel's core order.
    static func perCoreTicks() -> [CoreTicks] {
        var cpuCount: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        guard host_processor_info(host, PROCESSOR_CPU_LOAD_INFO, &cpuCount, &info, &infoCount) == KERN_SUCCESS,
              let info else { return [] }
        defer {
            let bytes = vm_size_t(Int(infoCount) * MemoryLayout<integer_t>.stride)
            vm_deallocate(mach_task_self_, vm_address_t(UInt(bitPattern: info)), bytes)
        }
        let stride = Int(CPU_STATE_MAX)
        return (0..<Int(cpuCount)).map { core in
            let base = core * stride
            return CoreTicks(
                user: UInt32(bitPattern: info[base + Int(CPU_STATE_USER)]),
                system: UInt32(bitPattern: info[base + Int(CPU_STATE_SYSTEM)]),
                idle: UInt32(bitPattern: info[base + Int(CPU_STATE_IDLE)]),
                nice: UInt32(bitPattern: info[base + Int(CPU_STATE_NICE)])
            )
        }
    }
}
