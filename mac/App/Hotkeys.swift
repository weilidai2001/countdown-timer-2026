import Carbon.HIToolbox

/// Shortcuts with Control and Option that work whichever app is in front. Carbon is old, but it is
/// the only way to do this without asking for permission to watch the whole keyboard.
@MainActor
final class Hotkeys {
    private static let signature: OSType = 0x4354_4D52 // "CTMR"

    private var handler: EventHandlerRef?
    private var keys: [EventHotKeyRef] = []
    private var actions: [() -> Void] = []

    init() {
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { _, event, context in
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            let index = Int(id.id)
            let hotkeys = Unmanaged<Hotkeys>.fromOpaque(context!).takeUnretainedValue()
            MainActor.assumeIsolated { hotkeys.actions[index]() }
            return noErr
        }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    /// Returns false when the shortcut isn't available.
    func register(_ keyCode: Int, action: @escaping () -> Void) -> Bool {
        var key: EventHotKeyRef?
        let id = EventHotKeyID(signature: Hotkeys.signature, id: UInt32(actions.count))
        let status = RegisterEventHotKey(
            UInt32(keyCode), UInt32(controlKey | optionKey), id, GetEventDispatcherTarget(), 0, &key)
        guard status == noErr, let key else { return false }
        keys.append(key)
        actions.append(action)
        return true
    }

    func unregisterAll() {
        keys.forEach { UnregisterEventHotKey($0) }
        keys = []
        if let handler { RemoveEventHandler(handler) }
        handler = nil
    }
}
