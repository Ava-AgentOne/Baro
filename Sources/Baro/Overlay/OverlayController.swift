import AppKit

/// A panel that never takes the keyboard from the game.
final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// The game overlay (2026-12-11, for 1.0; pictures: Design/overlay): a see-through panel of live
/// readings over everything, full-screen games included, on every desktop. Shown only when he asks:
/// the shortcut (⌃⌥⌘O at first), the menu line, or Settings; hidden at every launch. Clicks go
/// through it. While Settings is open it can be dragged into place.
final class OverlayController {
    var onShownChange: ((Bool) -> Void)?
    /// While Settings is open: the overlay takes the mouse so it can be dragged.
    var isArranging = false {
        didSet { applyArranging() }
    }
    private(set) var isShown = false
    /// `--test-overlay` only: screenshots may take it, so it can be checked on screen.
    var allowsCapture = false

    private let panel: OverlayPanel
    private let view = OverlayView()
    private let readings: OverlayReadings
    private weak var sampler: Sampler?
    private let hotKey = HotKey()
    private let frames = FrameCounter()
    private var registered: (code: UInt32, modifiers: UInt32)?
    private var history: [String: [Double]] = [:]
    private var lastGraphStep: Date?
    private var placing = false
    private var moveObserver: NSObjectProtocol?

    init(modules: [TelemetryModule], sampler: Sampler) {
        readings = OverlayReadings(modules: modules)
        self.sampler = sampler
        panel = OverlayPanel(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        // Above full-screen apps and on every desktop, out of the window cycle.
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.contentView = view
        readings.framesPerSecond = { [weak self] in self?.frames.framesPerSecond() }
        hotKey.onPress = { [weak self] in self?.toggle() }
        OverlaySettings.shown = false
        registerHotKey()
        moveObserver = NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel,
                                                              queue: .main) { [weak self] _ in self?.panelMoved() }
    }

    /// The shortcut and the menu line.
    func toggle() {
        OverlaySettings.shown.toggle()
        settingsChanged()
    }

    /// After any setting changed: shows, hides or redraws it, and takes a new shortcut.
    func settingsChanged() {
        registerHotKey()
        let wanted = OverlaySettings.shown
        if wanted != isShown {
            wanted ? show() : hide()
        } else if isShown {
            apply()
            refresh(force: true)
        }
    }

    private func show() {
        isShown = true
        history = [:]
        lastGraphStep = nil
        apply()
        refresh(force: true)
        panel.orderFrontRegardless()
        onShownChange?(true)
    }

    private func hide() {
        isShown = false
        panel.orderOut(nil)
        frames.stop()
        sampler?.setOverlay([], interval: 1)
        onShownChange?(false)
    }

    /// The choices that don't change each second.
    private func apply() {
        view.layout = OverlaySettings.layout
        view.scale = OverlaySettings.scale
        view.background = OverlaySettings.background
        view.colours = OverlaySettings.colours
        panel.sharingType = OverlaySettings.inRecordings || allowsCapture ? .readOnly : .none
        sampler?.setOverlay(readings.modules(for: OverlaySettings.shownReadings), interval: OverlaySettings.refresh)
        applyArranging()
    }

    /// Each time the sampler has read (and when a setting changed).
    func refresh(force: Bool = false) {
        guard isShown else { return }
        let shown = OverlaySettings.shownReadings
        // FPS: the screen in front counted only while FPS shows (a game may move to another screen).
        if shown.contains(.fps) { frames.run(on: NSScreen.main) } else { frames.stop() }
        let lines = readings.lines(shown)
        let now = Date()
        if force || lastGraphStep.map({ now.timeIntervalSince($0) >= OverlaySettings.refresh * 0.9 }) ?? true {
            for line in lines {
                guard let value = line.graphValue else { continue }
                var values = history[line.label] ?? []
                values.append(value)
                if values.count > 60 { values.removeFirst(values.count - 60) }
                history[line.label] = values
            }
            lastGraphStep = now
        }
        view.lines = lines
        view.graphs = history
        place()
        view.needsDisplay = true
    }

    /// Its spot on the screen in front (the game's): a corner or an edge, kept clear of the camera
    /// notch, or where it was dragged.
    private func place() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let size = view.fittingSize()
        let frame = screen.frame, margin: CGFloat = 14
        let room = NSRect(x: frame.minX + margin, y: frame.minY + margin, width: frame.width - margin * 2,
                          height: frame.height - screen.safeAreaInsets.top - margin * 2)
        let origin: NSPoint
        switch OverlaySettings.position {
        case .topLeft: origin = NSPoint(x: room.minX, y: room.maxY - size.height)
        case .topCenter: origin = NSPoint(x: room.midX - size.width / 2, y: room.maxY - size.height)
        case .topRight: origin = NSPoint(x: room.maxX - size.width, y: room.maxY - size.height)
        case .middleLeft: origin = NSPoint(x: room.minX, y: room.midY - size.height / 2)
        case .middleRight: origin = NSPoint(x: room.maxX - size.width, y: room.midY - size.height / 2)
        case .bottomLeft: origin = NSPoint(x: room.minX, y: room.minY)
        case .bottomCenter: origin = NSPoint(x: room.midX - size.width / 2, y: room.minY)
        case .bottomRight: origin = NSPoint(x: room.maxX - size.width, y: room.minY)
        case .custom:
            let spot = OverlaySettings.custom ?? NSPoint(x: 0, y: 1)
            origin = NSPoint(x: room.minX + spot.x * max(0, room.width - size.width),
                             y: room.minY + spot.y * max(0, room.height - size.height))
        }
        let target = NSRect(origin: NSPoint(x: origin.x.rounded(), y: origin.y.rounded()), size: size)
        if panel.frame != target {
            placing = true
            panel.setFrame(target, display: false)
            placing = false
        }
        view.frame = NSRect(origin: .zero, size: size)
    }

    /// Dragged while Settings is open: remembered as 0–1 across and up the screen.
    private func panelMoved() {
        guard isArranging, !placing, let screen = panel.screen ?? NSScreen.main else { return }
        let frame = screen.frame, margin: CGFloat = 14
        let room = NSRect(x: frame.minX + margin, y: frame.minY + margin, width: frame.width - margin * 2,
                          height: frame.height - screen.safeAreaInsets.top - margin * 2)
        let size = panel.frame.size
        let x = (panel.frame.minX - room.minX) / max(1, room.width - size.width)
        let y = (panel.frame.minY - room.minY) / max(1, room.height - size.height)
        OverlaySettings.setCustom(NSPoint(x: min(1, max(0, x)), y: min(1, max(0, y))))
    }

    private func applyArranging() {
        let arranging = isArranging && isShown
        panel.ignoresMouseEvents = !arranging
        panel.isMovableByWindowBackground = arranging
        if view.showsFrame != arranging {
            view.showsFrame = arranging
            view.needsDisplay = true
        }
    }

    private func registerHotKey() {
        let key = OverlaySettings.hotKey
        guard registered.map({ $0.code != key.code || $0.modifiers != key.modifiers }) ?? true else { return }
        hotKey.register(code: key.code, modifiers: key.modifiers)
        registered = (key.code, key.modifiers)
    }
}
