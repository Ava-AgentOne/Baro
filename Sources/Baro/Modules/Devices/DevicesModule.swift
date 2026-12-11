import AppKit

/// The batteries of other devices: mice, keyboards, headphones, game controllers (2026-12-10,
/// pictures: Design/devices, his pick 1). One row under Battery with the lowest charge and whose it
/// is, red from 20% down; it hides when no such device is connected, so it works on a Mac Studio
/// too. No graph (taken out on request, 2026-12-11), so nothing is read while the menu is closed:
/// the devices are read as it opens, then every 5 s.
final class DevicesModule: TelemetryModule {
    let id = "devices"
    let title = "Devices"
    let rowIcon: RowIcon? = .symbol("computermouse")
    let isAvailable = true
    let menuInterval: TimeInterval = 5

    private(set) var devices: [DeviceBattery] = []
    private var showingSample = false

    init() {
        devices = DeviceBatteries.read()
    }

    func sample(_ level: SampleLevel) {
        guard !showingSample else { return }
        devices = DeviceBatteries.read()
    }

    var isShown: Bool { !devices.isEmpty }

    /// The one most in need of a charge: the lowest that isn't charging (else the lowest).
    var lowest: DeviceBattery? {
        devices.filter { !$0.charging }.min { $0.level < $1.level } ?? devices.min { $0.level < $1.level }
    }

    /// Like the Mac's battery: green while charging, red from the level macOS warns at, else blue.
    static func colour(_ device: DeviceBattery) -> NSColor {
        device.charging ? Palette.charging : device.isLow ? Palette.red : Palette.accent
    }

    /// "Charging · Mouse", "Low: charge it soon · Keyboard", "Bluetooth · Mouse".
    static func state(_ device: DeviceBattery) -> String {
        let first = device.charging ? "Charging"
            : device.isLow ? "Low: charge it soon"
            : device.connection.isEmpty ? "Connected" : device.connection
        return "\(first) · \(device.kind.rawValue)"
    }

    var row: RowSummary {
        guard let lowest else { return RowSummary(value: "–", detail: "No devices", fraction: 0) }
        let detail: String
        if devices.count == 1 {
            detail = Self.state(lowest)
        } else if devices.allSatisfy(\.charging) {
            detail = "\(devices.count) devices · charging"
        } else {
            detail = "\(devices.count) devices · lowest: \(lowest.kind.word)"
        }
        var summary = RowSummary(value: Format.percent(lowest.level), detail: detail, fraction: lowest.level)
        summary.barColor = Self.colour(lowest)
        if lowest.isLow { summary.iconColor = Palette.red }
        return summary
    }

    func makePanelView() -> NSView? {
        DevicesPanelView(module: self)
    }
}

extension DevicesModule {
    /// `--render` only: made-up devices (the pictures are published), kept from then on.
    func showSample(_ devices: [DeviceBattery]) {
        showingSample = true
        self.devices = devices
    }
}
