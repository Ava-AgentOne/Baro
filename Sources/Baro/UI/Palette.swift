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
    /// The battery on its charger (2026-12-07): macOS's own green, which follows light and dark.
    static let charging = NSColor.systemGreen
    static let red = NSColor(hex: 0xdc3c3d)

    /// The network speeds in the menu bar sit on a dark see-through pill (asked for 2026-12-07:
    /// on a light menu bar the coloured numbers were barely visible), first 75% black, then 30%
    /// more see-through on request (52%). On the pill, brighter steps of the orange and blue: on
    /// his brown-and-dark menu bar about 4.9 and 4.3 times the pill's brightness; on a very
    /// light bar only about 2 times, so there they read less well.
    static let speedPill = NSColor.black.withAlphaComponent(0.52)
    /// The thin frame round each part of the menu bar icon, grey like iStat Menus' (2026-12-07):
    /// see-through white on a dark menu bar, see-through black on a light one.
    static let iconFrame = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(white: 1, alpha: 0.5) : NSColor(white: 0, alpha: 0.35)
    }
    static let speedUp = NSColor(hex: 0xff8c4a)
    static let speedDown = NSColor(hex: 0x4da3ff)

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
