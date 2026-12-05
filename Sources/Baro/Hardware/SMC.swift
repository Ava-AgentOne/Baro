import Foundation
import IOKit

/// Read-only access to the System Management Controller: temperatures, fans, power keys.
/// No admin rights needed. Key names are four characters ("Tp01"); Apple doesn't document them.
final class SMC {
    /// The structure AppleSMC expects: it must be exactly 80 bytes, like the C version.
    private struct KeyData {
        struct Version { var major: UInt8 = 0, minor: UInt8 = 0, build: UInt8 = 0, reserved: UInt8 = 0; var release: UInt16 = 0 }
        struct PowerLimit { var version: UInt16 = 0, length: UInt16 = 0; var cpu: UInt32 = 0, gpu: UInt32 = 0, memory: UInt32 = 0 }
        struct KeyInfo { var dataSize: UInt32 = 0, dataType: UInt32 = 0; var attributes: UInt8 = 0 }
        var key: UInt32 = 0
        var version = Version()
        var powerLimit = PowerLimit()
        var keyInfo = KeyInfo()
        var padding: UInt16 = 0
        var result: UInt8 = 0
        var status: UInt8 = 0
        var command: UInt8 = 0
        var data32: UInt32 = 0
        var bytes: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                    UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                    UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                    UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) =
            (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    }

    private enum Command: UInt8 {
        case read = 5
        case keyAtIndex = 8
        case keyInfo = 9
    }

    struct Info {
        let size: Int
        let type: String   // "flt ", "sp78", "ui8 "…
    }

    private var connection: io_connect_t = 0
    private var infoCache: [String: Info?] = [:]

    init() {
        guard MemoryLayout<KeyData>.stride == 80 else { return }   // layout changed: stay closed
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != 0 else { return }
        defer { IOObjectRelease(service) }
        if IOServiceOpen(service, mach_task_self_, 0, &connection) != KERN_SUCCESS {
            connection = 0
        }
    }

    deinit {
        if connection != 0 { IOServiceClose(connection) }
    }

    var isOpen: Bool { connection != 0 }

    /// Every key the SMC knows, in its own order. Slow (one call per key): do it once.
    func allKeys() -> [String] {
        guard let count = read("#KEY").map({ Int($0) }), count > 0, count < 20_000 else { return [] }
        var keys: [String] = []
        keys.reserveCapacity(count)
        for index in 0..<count {
            var input = KeyData()
            input.command = Command.keyAtIndex.rawValue
            input.data32 = UInt32(index)
            if let output = call(input) {
                keys.append(Self.text(output.key))
            }
        }
        return keys
    }

    func info(_ key: String) -> Info? {
        if let cached = infoCache[key] { return cached }
        var input = KeyData()
        input.key = Self.code(key)
        input.command = Command.keyInfo.rawValue
        let result = call(input).map { Info(size: Int($0.keyInfo.dataSize), type: Self.text($0.keyInfo.dataType)) }
        infoCache[key] = result
        return result
    }

    /// A key's value as a number, or nil if it doesn't exist or has a type we don't decode.
    func read(_ key: String) -> Double? {
        guard let info = info(key), info.size > 0, info.size <= 32 else { return nil }
        var input = KeyData()
        input.key = Self.code(key)
        input.keyInfo.dataSize = UInt32(info.size)
        input.command = Command.read.rawValue
        guard let output = call(input) else { return nil }
        let raw = withUnsafeBytes(of: output.bytes) { Array($0.prefix(info.size)) }
        return Self.decode(raw, type: info.type)
    }

    private func call(_ input: KeyData) -> KeyData? {
        guard connection != 0 else { return nil }
        var input = input
        var output = KeyData()
        var outputSize = MemoryLayout<KeyData>.stride
        let result = IOConnectCallStructMethod(connection, 2, &input, MemoryLayout<KeyData>.stride, &output, &outputSize)
        return result == KERN_SUCCESS && output.result == 0 ? output : nil
    }

    private static func decode(_ raw: [UInt8], type: String) -> Double? {
        func bigEndian() -> UInt64 { raw.reduce(0) { $0 << 8 | UInt64($1) } }
        switch type {
        case "flt ":   // Apple silicon: little-endian 32-bit float
            guard raw.count == 4 else { return nil }
            let bits = UInt32(raw[0]) | UInt32(raw[1]) << 8 | UInt32(raw[2]) << 16 | UInt32(raw[3]) << 24
            return Double(Float(bitPattern: bits))
        case "sp78":
            guard raw.count == 2 else { return nil }
            return Double(Int16(bitPattern: UInt16(raw[0]) << 8 | UInt16(raw[1]))) / 256
        case "fpe2":
            guard raw.count == 2 else { return nil }
            return Double(UInt16(raw[0]) << 8 | UInt16(raw[1])) / 4
        case "ui8 ", "ui16", "ui32", "ui64":
            return Double(bigEndian())
        case "si8 ", "si16", "si32", "si64":
            let value = bigEndian()
            let bits = raw.count * 8
            let signed = bits < 64 && value >= (1 << (bits - 1)) ? Int64(value) - (1 << bits) : Int64(bitPattern: value)
            return Double(signed)
        default:
            return nil
        }
    }

    private static func code(_ key: String) -> UInt32 {
        key.utf8.prefix(4).reduce(0) { $0 << 8 | UInt32($1) }
    }

    private static func text(_ code: UInt32) -> String {
        let bytes = [24, 16, 8, 0].map { UInt8((code >> UInt32($0)) & 0xff) }
        return String(decoding: bytes, as: UTF8.self)
    }
}
