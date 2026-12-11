import Carbon.HIToolbox

/// A keyboard shortcut that works whichever app is in front (the game), through the system's hot
/// key service: no Accessibility or Input Monitoring permission is needed (2026-12-11).
final class HotKey {
    var onPress: (() -> Void)?
    private var reference: EventHotKeyRef?
    private var handler: EventHandlerRef?

    init() {
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
            guard let userData else { return noErr }
            let hotKey = Unmanaged<HotKey>.fromOpaque(userData).takeUnretainedValue()
            DispatchQueue.main.async { hotKey.onPress?() }
            return noErr
        }, 1, &event, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    /// Replaces the shortcut. False when another app already holds it.
    @discardableResult
    func register(code: UInt32, modifiers: UInt32) -> Bool {
        if let reference { UnregisterEventHotKey(reference) }
        reference = nil
        let id = EventHotKeyID(signature: OSType(0x4261_726F), id: 1)   // "Baro"
        return RegisterEventHotKey(code, modifiers, id, GetApplicationEventTarget(), 0, &reference) == noErr
    }
}
