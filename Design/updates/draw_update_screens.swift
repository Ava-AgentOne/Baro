// Pictures of the update screens proposed for Phase 5 (rule 1: pictures first). Nothing here
// is in the app yet. It is compiled together with Baro's own sources, so the menu header, rows
// and dividers are the real ones; only the new pieces are drawn here. From the Baro folder:
//
//   swiftc -swift-version 5 -framework IOKit -o <scratch>/draw-update-screens \
//       $(find Sources/Baro -name '*.swift' ! -name main.swift) Design/updates/draw_update_screens.swift
//   <scratch>/draw-update-screens Design/updates
//
// Writes update-screens-light.png and update-screens-dark.png: the menu, the update window in
// three stages and the Settings window, side by side. The readings shown are made up.

import AppKit
import SwiftUI

@main
enum DrawUpdateScreens {
    static let current = "0.7.5"
    static let next = "0.8.0"
    static let notes = [
        "Baro looks for new versions by itself and installs them when you say so.",
        "Settings has a new Software update section.",
    ]

    static func main() {
        _ = NSApplication.shared
        let folder = CommandLine.arguments.dropFirst().first ?? "."
        let icon = NSImage(contentsOfFile: "Resources/AppIcon.icns") ?? NSImage()
        for (mode, name) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            guard let appearance = NSAppearance(named: name) else { continue }
            let background = NSColor.windowBackgroundColor
            let sheet = Sheet(
                appearance: appearance,
                menu: snapshot(menuView(), appearance: appearance, background: nil),
                windows: [
                    ("Ready", snapshot(hosting(UpdateWindowMock(stage: .ready, icon: icon)), appearance: appearance, background: background)),
                    ("Installing", snapshot(hosting(UpdateWindowMock(stage: .installing, icon: icon)), appearance: appearance, background: background)),
                    ("If it can't update itself", snapshot(hosting(UpdateWindowMock(stage: .problem, icon: icon)), appearance: appearance, background: background)),
                ],
                settings: snapshot(hosting(SettingsMock()), appearance: appearance, background: background))
            save(sheet.image(), to: "\(folder)/update-screens-\(mode).png")
        }
        print("Drawn into \(folder)")
    }

    /// The menu as it would look while a new version waits: Baro's real header, rows and
    /// commands, with the proposed line under the header.
    static func menuView() -> NSView {
        let rows: [(String, RowIcon, RowSummary)] = [
            ("CPU", .symbol("cpu"), RowSummary(value: "24%", detail: "55° · 3.11 GHz", fraction: 0.24)),
            ("RAM", .symbol("memorychip"), RowSummary(value: "47%", detail: "22.7 of 48 GB · pressure 20%", fraction: 0.47, alert: 0.2)),
            ("SSD", .symbol("internaldrive"), RowSummary(value: "39%", detail: "559 GB free of 995 GB · 35°", fraction: 0.39)),
            ("GPU", .drawn(.graphicsCard), RowSummary(value: "18%", detail: "50° · 1.1 GB in use", fraction: 0.18)),
        ]
        var pieces: [NSView] = [MenuHeaderView(title: "MacBook Pro", subtitle: "Apple M5 Pro · 18 cores · 48 GB"),
                                UpdateBannerView(version: next),
                                MenuSeparatorView()]
        for (title, icon, summary) in rows {
            pieces.append(MenuRowView(title: title, icon: icon, summary: summary))
        }
        pieces += [MenuSeparatorView(),
                   MenuActionView(title: "Settings…", shortcut: "⌘,", roundBottom: false) {},
                   MenuActionView(title: "Quit Baro", shortcut: "⌘Q", roundBottom: true) {}]
        let menu = TopDownView(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width,
                                             height: pieces.reduce(0) { $0 + $1.frame.height }))
        var top: CGFloat = 0
        for piece in pieces {
            piece.frame.origin = NSPoint(x: 0, y: top)
            menu.addSubview(piece)
            top += piece.frame.height
        }
        return menu
    }

    static func hosting<V: View>(_ view: V) -> NSView {
        let hosting = NSHostingView(rootView: view)
        hosting.frame = NSRect(origin: .zero, size: hosting.fittingSize)
        return hosting
    }

    /// A view drawn into a 2× picture, laid out in an off-screen window first (SwiftUI needs one).
    static func snapshot(_ view: NSView, appearance: NSAppearance, background: NSColor?) -> NSImage {
        let size = view.frame.size
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = view
        view.frame = NSRect(origin: .zero, size: size)
        view.layoutSubtreeIfNeeded()
        let scale: CGFloat = 2
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale),
                                         pixelsHigh: Int(size.height * scale), bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0) else { return NSImage() }
        rep.size = size
        if let background {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            appearance.performAsCurrentDrawingAppearance {
                background.setFill()
                NSRect(origin: .zero, size: size).fill()
            }
            NSGraphicsContext.restoreGraphicsState()
        }
        view.cacheDisplay(in: view.bounds, to: rep)
        let image = NSImage(size: size)
        image.addRepresentation(rep)
        return image
    }

    static func save(_ image: NSImage, to path: String) {
        let size = image.size
        let scale: CGFloat = 2
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale),
                                         pixelsHigh: Int(size.height * scale), bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}

/// Proposed: the line under the menu's header while a new version waits. Its icon sits in the
/// rows' icon column and its text lines up with the rows' names.
final class UpdateBannerView: NSView {
    private let version: String

    init(version: String) {
        self.version = version
        super.init(frame: NSRect(x: 0, y: 0, width: MenuRowView.size.width, height: 38))
    }

    required init?(coder: NSCoder) {
        fatalError("built in code")
    }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        PanelDrawing.solidBackground(bounds, topRadius: 0, bottomRadius: 0)
        let dark = NSAppearance.currentDrawing().bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let card = NSRect(x: 9, y: 3, width: bounds.width - 18, height: 30)
        (dark ? NSColor(hex: 0x338ced, alpha: 0.22) : NSColor(hex: 0x257de0, alpha: 0.12)).setFill()
        NSBezierPath(roundedRect: card, xRadius: 8, yRadius: 8).fill()
        let symbol = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.white, Palette.accent]))
        if let image = NSImage(systemSymbolName: "arrow.down.circle.fill", accessibilityDescription: "New version")?
            .withSymbolConfiguration(symbol) {
            let size = image.size
            image.draw(in: NSRect(x: (14 + (22 - size.width) / 2).rounded(), y: (card.midY - size.height / 2).rounded(),
                                  width: size.width, height: size.height),
                       from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        }
        NSAttributedString(string: "Baro \(version) is ready", attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: NSColor.labelColor,
        ]).draw(at: NSPoint(x: 44, y: card.minY + 6))
        let action = NSAttributedString(string: "Install…", attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: Palette.accent,
        ])
        action.draw(at: NSPoint(x: card.maxX - 10 - action.size().width, y: card.minY + 6))
    }
}

/// Proposed: the update window, in three stages.
struct UpdateWindowMock: View {
    enum Stage { case ready, installing, problem }
    let stage: Stage
    let icon: NSImage

    private var title: String {
        switch stage {
        case .ready: return "Baro \(DrawUpdateScreens.next) is ready"
        case .installing: return "Updating Baro to \(DrawUpdateScreens.next)"
        case .problem: return "Baro couldn't update itself"
        }
    }

    private var subtitle: String {
        switch stage {
        case .ready: return "You have \(DrawUpdateScreens.current)."
        case .installing: return "This takes a few seconds."
        case .problem: return "Nothing was changed: Baro \(DrawUpdateScreens.current) keeps running."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 14) {
                Image(nsImage: icon).resizable().interpolation(.high).frame(width: 60, height: 60)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 15, weight: .semibold))
                    Text(subtitle).font(.callout).foregroundStyle(.secondary)
                }
            }
            switch stage {
            case .ready:
                VStack(alignment: .leading, spacing: 6) {
                    Text("What's new").font(.callout.weight(.semibold))
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(DrawUpdateScreens.notes, id: \.self) { note in
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text("•")
                                Text(note).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .font(.callout)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.06)))
                }
                HStack(spacing: 8) {
                    Text("Baro closes and reopens by itself.")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer(minLength: 8)
                    Button("Later") {}
                    BlueButton("Install Now")
                }
            case .installing:
                VStack(alignment: .leading, spacing: 6) {
                    BlueProgressBar(fraction: 0.62, width: 400)
                    Text("Downloading… 0.9 of 1.4 MB").font(.callout).foregroundStyle(.secondary)
                }
                HStack {
                    Spacer()
                    Button("Cancel") {}
                }
            case .problem:
                Text("Baro can only replace itself when it's in your Applications folder. Drag Baro into Applications, open it from there, then choose Install again.")
                    .font(.callout).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Spacer()
                    Button("Open Download Page") {}
                    BlueButton("OK")
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 18)
        .frame(width: 440, alignment: .leading)
    }
}

/// Today's Settings window with the proposed changes: a Software update section, "Updates"
/// renamed "Refresh" (it is how often the icon moves), and the note at the bottom.
struct SettingsMock: View {
    var body: some View {
        Form {
            Section("Menu bar icon") {
                Picker("Style", selection: .constant("cores")) {
                    styleChoice("Moving graph", note: "CPU use over the last few seconds", image: graphPreview).tag("graph")
                    styleChoice("Core bars", note: "One bar per core, coloured by how busy it is", image: coresPreview).tag("cores")
                }
                .pickerStyle(.radioGroup)
                Picker("Colour", selection: .constant(false)) {
                    Text("Colour").tag(false)
                    Text("Plain, like Apple's icons").tag(true)
                }
                .pickerStyle(.radioGroup)
                Picker("Refresh", selection: .constant(2.0)) {
                    Text("Every second").tag(1.0)
                    Text("Every 2 seconds").tag(2.0)
                    Text("Every 5 seconds").tag(5.0)
                }
            }
            Section("Menu and panels") {
                Picker("Appearance", selection: .constant("auto")) {
                    Text("Automatic").tag("auto")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                .pickerStyle(.segmented)
            }
            Section("General") {
                Toggle("Open Baro at login", isOn: .constant(false))
            }
            Section("Software update") {
                LabeledContent("Check for new versions automatically") { OnSwitch() }
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Baro \(DrawUpdateScreens.current) is the newest version")
                        Text("Checked today at 10:42").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Check Now") {}
                }
            }
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Baro \(DrawUpdateScreens.current)").font(.headline)
                    Text("Reads Apple M5 Pro's own sensors and counters. Nothing about your Mac is sent anywhere: to look for new versions, Baro only downloads a small file from its GitHub page.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
    }

    private func styleChoice(_ title: String, note: String, image: NSImage) -> some View {
        HStack(spacing: 10) {
            Image(nsImage: image).frame(width: 60, height: 18, alignment: .leading)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                Text(note).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var graphPreview: NSImage {
        IconRenderer.movingGraph([0.08, 0.12, 0.1, 0.18, 0.15, 0.3, 0.45, 0.62, 0.75, 0.5, 0.35, 0.22, 0.15, 0.12, 0.1, 0.09],
                                 plain: false)
    }

    private var coresPreview: NSImage {
        let pattern = [0.45, 0.2, 0.7, 0.1, 0.35, 0.55, 0.15, 0.3]
        let groups = [6, 12].enumerated().map { group, count in
            (0..<count).map { pattern[($0 + group * 3) % pattern.count] * (group == 0 ? 1 : 0.6) }
        }
        return IconRenderer.coreBars(groups, plain: false)
    }
}

/// The overview: three columns, each with a heading and a short note.
struct Sheet {
    let appearance: NSAppearance
    let menu: NSImage
    let windows: [(caption: String, image: NSImage)]
    let settings: NSImage

    private static let margin: CGFloat = 40
    private static let gap: CGFloat = 56
    private static let titleBar: CGFloat = 28
    private static let headingHeight: CGFloat = 96

    func image() -> NSImage {
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let column1 = Self.margin
        let column2 = column1 + menu.size.width + Self.gap
        let windowWidth = windows.map(\.image.size.width).max() ?? 440
        let column3 = column2 + windowWidth + Self.gap
        let top = Self.margin + Self.headingHeight
        let windowsHeight = windows.reduce(0) { $0 + 22 + Self.titleBar + $1.image.size.height + 30 }
        let size = NSSize(width: column3 + settings.size.width + Self.margin,
                          height: top + max(menu.size.height, windowsHeight, Self.titleBar + settings.size.height) + Self.margin)
        return NSImage(size: size, flipped: true) { rect in
            appearance.performAsCurrentDrawingAppearance {
                NSColor(hex: dark ? 0x141416 : 0xdfe2e7).setFill()
                rect.fill()

                heading("1 · In the menu",
                        note: "While a new version waits, a line appears under the Mac's name. Clicking it opens the update window.",
                        x: column1, width: menu.size.width)
                frame(menu, at: NSPoint(x: column1, y: top), title: nil, dark: dark)

                heading("2 · The update window",
                        note: "Opens when you click that line. With choice A it also opens by itself, once for each new version, without taking the keyboard from what you are doing.",
                        x: column2, width: windowWidth)
                var y = top
                for window in windows {
                    NSAttributedString(string: window.caption, attributes: [
                        .font: NSFont.systemFont(ofSize: 12, weight: .semibold), .foregroundColor: NSColor.secondaryLabelColor,
                    ]).draw(at: NSPoint(x: column2 + 2, y: y))
                    y += 22
                    frame(window.image, at: NSPoint(x: column2, y: y), title: "Baro Update", dark: dark)
                    y += Self.titleBar + window.image.size.height + 30
                }

                heading("3 · In Settings",
                        note: "A new Software update section. \"Updates\" (how often the icon moves) becomes \"Refresh\" so the two aren't mixed up, and the note at the bottom mentions the check.",
                        x: column3, width: settings.size.width)
                frame(settings, at: NSPoint(x: column3, y: top), title: "Baro Settings", dark: dark)
            }
            return true
        }
    }

    private func heading(_ title: String, note: String, x: CGFloat, width: CGFloat) {
        NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 17, weight: .bold), .foregroundColor: NSColor.labelColor,
        ]).draw(at: NSPoint(x: x, y: Self.margin))
        NSAttributedString(string: note, attributes: [
            .font: NSFont.systemFont(ofSize: 12.5), .foregroundColor: NSColor.secondaryLabelColor,
        ]).draw(with: NSRect(x: x, y: Self.margin + 28, width: width, height: Self.headingHeight - 34),
                options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
    }

    /// A piece with a soft shadow, rounded corners and, for windows, a title bar.
    private func frame(_ image: NSImage, at origin: NSPoint, title: String?, dark: Bool) {
        let bar = title == nil ? 0 : Self.titleBar
        let rect = NSRect(x: origin.x, y: origin.y, width: image.size.width, height: image.size.height + bar)
        let radius: CGFloat = title == nil ? 10 : 14
        let shape = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        let fill = title == nil ? NSColor(hex: dark ? 0x1c1c1e : 0xebebee) : NSColor.windowBackgroundColor

        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(dark ? 0.55 : 0.22)
        shadow.shadowBlurRadius = 22
        shadow.shadowOffset = NSSize(width: 0, height: -6)
        shadow.set()
        fill.setFill()
        shape.fill()
        NSGraphicsContext.restoreGraphicsState()

        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        if let title {
            for (index, hex) in [0xff5f57, 0xfebc2e, 0x28c840].enumerated() {
                NSColor(hex: UInt32(hex)).setFill()
                NSBezierPath(ovalIn: NSRect(x: rect.minX + 13 + CGFloat(index) * 20, y: rect.minY + 9, width: 12, height: 12)).fill()
            }
            let text = NSAttributedString(string: title, attributes: [
                .font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: NSColor.labelColor,
            ])
            text.draw(at: NSPoint(x: rect.midX - text.size().width / 2, y: rect.minY + 6))
        }
        image.draw(in: NSRect(x: rect.minX, y: rect.minY + bar, width: image.size.width, height: image.size.height),
                   from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        NSGraphicsContext.restoreGraphicsState()

        (dark ? NSColor.white.withAlphaComponent(0.14) : NSColor.black.withAlphaComponent(0.12)).setStroke()
        let border = NSBezierPath(roundedRect: rect.insetBy(dx: 0.25, dy: 0.25), xRadius: radius, yRadius: radius)
        border.lineWidth = 0.5
        border.stroke()
    }
}

/// An off-screen window counts as inactive, so macOS draws its blue controls grey. These stand in
/// for them in their active colours, as the user sees them: the main button, the progress bar
/// and a switch that is on.
struct BlueButton: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.system(size: 13))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(height: 23)
            .background(Capsule().fill(Color(nsColor: .controlAccentColor)))
    }
}

struct BlueProgressBar: View {
    let fraction: CGFloat
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color.primary.opacity(0.12)).frame(width: width, height: 6)
            Capsule().fill(Color(nsColor: .controlAccentColor)).frame(width: width * fraction, height: 6)
        }
    }
}

struct OnSwitch: View {
    var body: some View {
        ZStack(alignment: .trailing) {
            Capsule().fill(Color(nsColor: .controlAccentColor)).frame(width: 38, height: 15)
            Capsule().fill(Color.white).frame(width: 24, height: 13).padding(.trailing, 1)
        }
    }
}

/// A plain container whose y axis runs downward, for stacking the menu's pieces.
final class TopDownView: NSView {
    override var isFlipped: Bool { true }
}
