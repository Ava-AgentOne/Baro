import Foundation

enum Format {
    /// "12%"
    static func percent(_ fraction: Double) -> String {
        "\(Int((min(1, max(0, fraction)) * 100).rounded()))%"
    }

    /// An app's CPU use as a share of one core, like Activity Monitor: "1.8%", "24%", "130%".
    static func coreShare(_ cores: Double) -> String {
        let percent = max(0, cores * 100)
        return percent < 10 ? String(format: "%.1f%%", percent) : String(format: "%.0f%%", percent)
    }

    /// "3.54 GHz"
    static func gigahertz(_ megahertz: Double) -> String {
        String(format: "%.2f GHz", megahertz / 1000)
    }

    /// "46°"
    static func celsius(_ value: Double) -> String {
        "\(Int(value.rounded()))°"
    }

    // Memory uses binary units, as macOS does: 48 GB = 48 × 1024³ bytes.

    /// "1.0 GB", "640 MB"
    static func memory(_ bytes: UInt64) -> String {
        let gb = Double(bytes) / 1_073_741_824
        if gb >= 1 { return String(format: "%.1f GB", gb) }
        return String(format: "%.0f MB", Double(bytes) / 1_048_576)
    }

    /// "23.9", the number alone, for "23.9 of 48 GB"
    static func gigabytes(_ bytes: UInt64) -> String {
        String(format: "%.1f", Double(bytes) / 1_073_741_824)
    }

    /// "48 GB", a whole memory size
    static func memorySize(_ bytes: UInt64) -> String {
        "\(Int((Double(bytes) / 1_073_741_824).rounded())) GB"
    }

    // Disk sizes and speeds use decimal units, as Finder and Activity Monitor do.

    /// "564 GB", "1.2 TB", "9.5 GB"
    static func diskSize(_ bytes: Int64) -> String {
        let gb = Double(bytes) / 1_000_000_000
        if gb >= 1000 { return String(format: "%.1f TB", gb / 1000) }
        if gb >= 100 { return String(format: "%.0f GB", gb) }
        return String(format: "%.1f GB", gb)
    }

    /// "350 KB/s", "1.1 MB/s"
    static func rate(_ bytesPerSecond: Double) -> String {
        let value = max(0, bytesPerSecond)
        if value >= 1_000_000_000 { return String(format: "%.1f GB/s", value / 1_000_000_000) }
        if value >= 1_000_000 { return String(format: "%.1f MB/s", value / 1_000_000) }
        return String(format: "%.0f KB/s", value / 1000)
    }

    /// The menu bar's network speeds: never more than three digits, so the item keeps one
    /// width. "0 KB/s", "85 KB/s", "1.2 MB/s", "12 MB/s", "940 MB/s", "1.1 GB/s"
    static func shortRate(_ bytesPerSecond: Double) -> String {
        guard Settings.networkInBytes else { return bitRate(bytesPerSecond * 8) }
        let value = max(0, bytesPerSecond)
        if value < 999_500 { return "\(Int((value / 1000).rounded())) KB/s" }
        if value < 9_950_000 { return String(format: "%.1f MB/s", value / 1_000_000) }
        if value < 999_500_000 { return "\(Int((value / 1_000_000).rounded())) MB/s" }
        return String(format: "%.1f GB/s", value / 1_000_000_000)
    }

    /// A network link's speed: "286 Mbit/s", "1.2 Gbit/s", "10 Gbit/s"
    /// A network speed in the unit chosen in Settings: bits ("12.4 Mbit/s", the default since
    /// 2026-12-08, on request) or bytes ("1.6 MB/s", `Settings.networkInBytes`). Disk speeds stay
    /// in bytes (`rate`).
    static func networkRate(_ bytesPerSecond: Double) -> String {
        Settings.networkInBytes ? rate(bytesPerSecond) : bitRate(bytesPerSecond * 8)
    }

    /// "850 Kbit/s", "9.6 Mbit/s", "124 Mbit/s", "1.2 Gbit/s": steps of 1,000, as networks count, and
    /// three digits at most, so it also fits the menu bar's fixed width (`shortRate`).
    static func bitRate(_ bitsPerSecond: Double) -> String {
        let value = max(0, bitsPerSecond)
        if value < 999_500 { return "\(Int((value / 1000).rounded())) Kbit/s" }
        if value < 9_950_000 { return String(format: "%.1f Mbit/s", value / 1_000_000) }
        if value < 999_500_000 { return "\(Int((value / 1_000_000).rounded())) Mbit/s" }
        if value < 9_950_000_000 { return String(format: "%.1f Gbit/s", value / 1_000_000_000) }
        return "\(Int((value / 1_000_000_000).rounded())) Gbit/s"
    }

    /// The game overlay's strip (2026-12-11): "9.6M" and "680K" in bits, "1.2MB" and "85KB" in bytes.
    static func compactRate(_ bytesPerSecond: Double) -> String {
        let bytes = Settings.networkInBytes
        let value = max(0, bytesPerSecond) * (bytes ? 1 : 8)
        let (k, m, g) = bytes ? ("KB", "MB", "GB") : ("K", "M", "G")
        if value < 999_500 { return "\(Int((value / 1000).rounded()))\(k)" }
        if value < 9_950_000 { return String(format: "%.1f", value / 1_000_000) + m }
        if value < 999_500_000 { return "\(Int((value / 1_000_000).rounded()))\(m)" }
        return String(format: "%.1f", value / 1_000_000_000) + g
    }

    static func linkSpeed(bitsPerSecond: Double) -> String {
        let megabits = bitsPerSecond / 1_000_000
        if megabits < 999.5 { return "\(Int(megabits.rounded())) Mbit/s" }
        let gigabits = megabits / 1000
        return gigabits.rounded() == gigabits || gigabits >= 9.95
            ? "\(Int(gigabits.rounded())) Gbit/s" : String(format: "%.1f Gbit/s", gigabits)
    }

    /// "1,000", with this Mac's thousands separator
    /// A fan's speed in turns a minute, to the nearest 10: "2,950".
    static func rpm(_ value: Double) -> String {
        count(Int((value / 10).rounded()) * 10)
    }

    static func count(_ value: Int) -> String {
        NumberFormatter.localizedString(from: NSNumber(value: value), number: .decimal)
    }

    /// "640 mW", "1.2 W"
    static func power(milliwatts: Double) -> String {
        milliwatts >= 999.5 ? String(format: "%.1f W", milliwatts / 1000) : "\(Int(milliwatts.rounded())) mW"
    }

    /// "3 days, 3 hours", "5 hours, 12 min", "42 min"
    static func duration(_ seconds: TimeInterval) -> String {
        let minutes = Int(max(0, seconds) / 60)
        let hours = minutes / 60, days = hours / 24
        func plural(_ count: Int, _ word: String) -> String { "\(count) \(word)\(count == 1 ? "" : "s")" }
        if days > 0 { return "\(plural(days, "day")), \(plural(hours % 24, "hour"))" }
        if hours > 0 { return "\(plural(hours, "hour")), \(minutes % 60) min" }
        return "\(minutes) min"
    }
}
