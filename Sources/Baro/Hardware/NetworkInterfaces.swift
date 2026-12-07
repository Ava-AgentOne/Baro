import CoreWLAN
import Darwin
import Foundation
import SystemConfiguration

/// The kind of connection a network interface is.
enum NetworkKind: String {
    case wifi = "Wi-Fi"
    case ethernet = "Ethernet"
}

/// One interface's counters, as macOS reports them.
struct InterfaceReading {
    /// Bytes since the interface started. Normal apps get only the lower 32 bits (proven on
    /// macOS 27 in Mac Status), so they wrap at 4.29 GB: use `NetworkInterfaces.change`.
    let received: UInt64
    let sent: UInt64
    /// The link speed the driver reports (Wi-Fi's current rate, or the cable's); 0 when unknown.
    let linkBitsPerSecond: UInt64
    let running: Bool
}

/// The connection in use: what the menu row and the panel describe.
struct NetworkConnection {
    let interface: String          // "en0"
    let kind: NetworkKind
    let address: String?           // its IPv4 address on the local network
    let linkBitsPerSecond: UInt64  // 0 when unknown
    let vpn: Bool                  // a VPN carries an address of its own (full or split tunnel)
}

/// Readings about the Mac's network interfaces. Every read here is cheap (well under a
/// millisecond), except `kinds()`, which asks macOS's network settings and is kept for a while.
enum NetworkInterfaces {
    /// Every interface's byte counters and link speed (sysctl NET_RT_IFLIST2).
    static func read() -> [String: InterfaceReading] {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var length = 0
        guard sysctl(&mib, 6, nil, &length, nil, 0) == 0, length > 0 else { return [:] }
        length += 4096   // room for an interface that appears in between
        var buffer = [UInt8](repeating: 0, count: length)
        guard sysctl(&mib, 6, &buffer, &length, nil, 0) == 0 else { return [:] }

        var result: [String: InterfaceReading] = [:]
        buffer.withUnsafeBytes { raw in
            let headerSize = MemoryLayout<if_msghdr2>.size
            var offset = 0
            while offset + 4 <= length {
                let messageLength = Int(raw.loadUnaligned(fromByteOffset: offset, as: UInt16.self))
                guard messageLength > 0 else { break }
                defer { offset += messageLength }
                guard Int32(raw[offset + 3]) == RTM_IFINFO2, offset + headerSize <= length else { continue }
                let message = raw.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self)
                guard let name = interfaceName(raw, at: offset + headerSize, end: offset + messageLength,
                                               index: message.ifm_index) else { continue }
                let flags = message.ifm_flags
                result[name] = InterfaceReading(received: message.ifm_data.ifi_ibytes,
                                                sent: message.ifm_data.ifi_obytes,
                                                linkBitsPerSecond: message.ifm_data.ifi_baudrate,
                                                running: flags & IFF_UP != 0 && flags & IFF_RUNNING != 0)
            }
        }
        return result
    }

    /// The name sits in the link-level address that follows each interface's message; the
    /// index lookup is the fallback.
    private static func interfaceName(_ raw: UnsafeRawBufferPointer, at offset: Int, end: Int, index: UInt16) -> String? {
        // sockaddr_dl: length, family, index (2), type, name length, address length,
        // selector length, then the name.
        if offset + 8 <= end, Int32(raw[offset + 1]) == AF_LINK {
            let nameLength = Int(raw[offset + 5])
            if nameLength > 0, nameLength <= Int(IF_NAMESIZE), offset + 8 + nameLength <= end {
                let bytes = Array(raw[(offset + 8)..<(offset + 8 + nameLength)])
                return String(decoding: bytes, as: UTF8.self)
            }
        }
        var name = [CChar](repeating: 0, count: Int(IF_NAMESIZE))
        return if_indextoname(UInt32(index), &name) != nil ? String(cString: name) : nil
    }

    /// Bytes moved between two reads of one counter. A counter that went back has either
    /// wrapped at 32 bits (count the rest of the way round) or restarted, as when an adapter is
    /// plugged in again: a "wrap" larger than the link could carry in that time is a restart,
    /// counted from zero instead of showing as a burst of gigabytes.
    static func change(from old: UInt64, to new: UInt64, linkBitsPerSecond: UInt64, seconds: TimeInterval) -> UInt64 {
        if new >= old { return new - old }
        let wrapped = (new &- old) & 0xFFFF_FFFF
        let fastest = linkBitsPerSecond > 0 ? Double(linkBitsPerSecond) / 8 : 1_250_000_000
        let possible = fastest * max(seconds, 0.5) * 1.5 + 1_000_000
        return Double(wrapped) <= possible ? wrapped : (Double(new) <= possible ? new : 0)
    }

    /// The Mac's real connections by interface name: its Wi-Fi and its Ethernet ports
    /// (Thunderbolt and USB adapters included). VPNs, bridges and the Mac's own internal links
    /// are left out, so a VPN's traffic isn't counted twice (once inside it, once on the Wi-Fi).
    static func kinds() -> [String: NetworkKind] {
        guard let all = SCNetworkInterfaceCopyAll() as? [SCNetworkInterface] else { return [:] }
        var result: [String: NetworkKind] = [:]
        for interface in all {
            guard let name = SCNetworkInterfaceGetBSDName(interface) as String?,
                  let type = SCNetworkInterfaceGetInterfaceType(interface) else { continue }
            if CFEqual(type, kSCNetworkInterfaceTypeIEEE80211) {
                result[name] = .wifi
            } else if CFEqual(type, kSCNetworkInterfaceTypeEthernet) {
                result[name] = .ethernet
            }
        }
        return result
    }

    /// The connection in use: the one macOS sends traffic through, or, while a VPN is that
    /// one, the real connection under it (a cable before Wi-Fi, as macOS orders them).
    static func connection(kinds: [String: NetworkKind], readings: [String: InterfaceReading]) -> NetworkConnection? {
        let addresses = ipv4Addresses()
        let tunnels = ["utun", "ipsec", "ppp", "tun", "tap", "wg"]
        let vpn = addresses.keys.contains { name in tunnels.contains { name.hasPrefix($0) } }
        let candidates = kinds.keys.filter { name in
            addresses[name] != nil && (readings[name]?.running ?? false)
        }
        let primary = primaryInterface()
        let chosen = candidates.first { $0 == primary }
            ?? candidates.sorted { a, b in
                (kinds[a] == .ethernet ? 0 : 1, a) < (kinds[b] == .ethernet ? 0 : 1, b)
            }.first
        guard let chosen, let kind = kinds[chosen] else { return nil }
        return NetworkConnection(interface: chosen, kind: kind, address: addresses[chosen],
                                 linkBitsPerSecond: readings[chosen]?.linkBitsPerSecond ?? 0, vpn: vpn)
    }

    /// IPv4 addresses by interface, leaving out self-assigned ones (169.254.x.x).
    private static func ipv4Addresses() -> [String: String] {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return [:] }
        defer { freeifaddrs(list) }
        var result: [String: String] = [:]
        var cursor = list
        while let entry = cursor {
            defer { cursor = entry.pointee.ifa_next }
            guard let address = entry.pointee.ifa_addr, address.pointee.sa_family == UInt8(AF_INET) else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(address, socklen_t(address.pointee.sa_len), &host, socklen_t(host.count),
                              nil, 0, NI_NUMERICHOST) == 0 else { continue }
            let text = String(cString: host)
            let name = String(cString: entry.pointee.ifa_name)
            if !text.hasPrefix("169.254."), !text.hasPrefix("127."), result[name] == nil { result[name] = text }
        }
        return result
    }

    private static let store = SCDynamicStoreCreate(nil, "Baro" as CFString, nil, nil)

    /// The interface macOS sends traffic through ("en0", or a VPN's "utun4").
    private static func primaryInterface() -> String? {
        guard let store,
              let global = SCDynamicStoreCopyValue(store, "State:/Network/Global/IPv4" as CFString) as? [String: Any] else {
            return nil
        }
        return global["PrimaryInterface"] as? String
    }
}

/// What the Wi-Fi reports about its link. The network's name is left out: macOS gives it only
/// to apps allowed to see the Mac's location.
struct WiFiDetails {
    let standard: String?        // "Wi-Fi 6 (802.11ax)"
    let band: String?            // "5 GHz"
    let channel: Int?
    let signal: Int              // dBm, e.g. -56
    let noise: Int               // dBm
    let transmitRate: Double     // Mbit/s, as the Wi-Fi menu's "Tx Rate"

    /// About 5 ms (10 ms the first time), so it is read off the main thread, with the app list.
    static func read() -> WiFiDetails? {
        guard let interface = CWWiFiClient.shared().interface(), interface.powerOn() else { return nil }
        let channel = interface.wlanChannel()
        var band: String?
        switch channel?.channelBand {
        case .band2GHz?: band = "2.4 GHz"
        case .band5GHz?: band = "5 GHz"
        case .band6GHz?: band = "6 GHz"
        default: band = nil
        }
        let standard: String?
        // By number, so a Mac on macOS 14 (whose list ends at 802.11ax) needs nothing newer.
        switch interface.activePHYMode().rawValue {
        case 1: standard = "802.11a"
        case 2: standard = "802.11b"
        case 3: standard = "802.11g"
        case 4: standard = "Wi-Fi 4 (802.11n)"
        case 5: standard = "Wi-Fi 5 (802.11ac)"
        case 6: standard = band == "6 GHz" ? "Wi-Fi 6E (802.11ax)" : "Wi-Fi 6 (802.11ax)"
        case 7: standard = "Wi-Fi 7 (802.11be)"
        case 0: return nil   // not connected
        default: standard = nil
        }
        return WiFiDetails(standard: standard, band: band, channel: channel.map { $0.channelNumber },
                           signal: interface.rssiValue(), noise: interface.noiseMeasurement(),
                           transmitRate: interface.transmitRate())
    }

    /// "Excellent", "Good", "Fair" or "Weak", from the signal strength.
    var quality: String {
        if signal >= -50 { return "Excellent" }
        if signal >= -60 { return "Good" }
        if signal >= -70 { return "Fair" }
        return "Weak"
    }
}
