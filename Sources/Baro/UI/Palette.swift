import AppKit

/// Baro's colours, checked with the dataviz palette validator against light (#f4f4f6)
/// and dark (#232326) menus. Blue is the main number, orange the second, aqua the third.
enum Palette {
    static let accent = dynamic(light: 0x257de0, dark: 0x338ced)
    static let track = dynamic(light: 0xcfe0f7, dark: 0x2b3f5c)
    static let second = dynamic(light: 0xf47230, dark: 0xe76624)
    static let third = dynamic(light: 0x00b894, dark: 0x00a888)
    /// Empty space in a dial (free memory, free disk). Dark: a groove darker than the cards.
    static let empty = dynamic(light: 0xdedee3, dark: 0x232326)
    /// Wash under a line chart: the accent at low strength.
    static let wash = dynamic(light: 0x257de0, dark: 0x338ced, alpha: 0.13)
    static let amber = NSColor(hex: 0xfbb315)
    static let red = NSColor(hex: 0xdc3c3d)

    /// Blue normally, amber from 70%, red from 90%.
    static func severity(_ fraction: Double) -> NSColor {
        fraction >= 0.9 ? red : fraction >= 0.7 ? amber : accent
    }

    /// For temperatures: 0 blue, 1 amber (from 80°C), 2 red (from 95°C). See `Heat`.
    static func heat(_ step: Int) -> NSColor {
        step >= 2 ? red : step == 1 ? amber : accent
    }

    /// A colour that picks its light or dark step from where it is drawn.
    private static func dynamic(light: UInt32, dark: UInt32, alpha: CGFloat = 1) -> NSColor {
        NSColor(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(hex: hex, alpha: alpha)
        }
    }
}

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xff) / 255,
                  green: CGFloat((hex >> 8) & 0xff) / 255,
                  blue: CGFloat(hex & 0xff) / 255,
                  alpha: alpha)
    }
}
