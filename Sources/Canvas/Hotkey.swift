import Carbon.HIToolbox
import Foundation

/// A global hotkey via Carbon's RegisterEventHotKey. Works without Accessibility permission
/// and fires even while another app is frontmost — that's what makes "come back to the canvas" possible.
final class Hotkey {
    /// Callbacks, not the hotkeys themselves: holding the objects here would keep them from ever being
    /// released, so never unregistered, and registering the same keys again would fail (-9878).
    private static var callbacks: [UInt32: @MainActor () -> Void] = [:]
    private static var nextID: UInt32 = 1
    private static var handlerInstalled = false

    private let id: UInt32
    private var ref: EventHotKeyRef?

    init(keyCode: UInt32, modifiers: UInt32, callback: @escaping @MainActor () -> Void) {
        id = Hotkey.nextID
        Hotkey.nextID += 1
        Hotkey.callbacks[id] = callback
        Hotkey.installHandlerIfNeeded()

        let hotKeyID = EventHotKeyID(signature: OSType(0x4341_4E56) /* 'CANV' */, id: id)
        let status = RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &ref)
        if status != noErr { Log.note("Hotkey: RegisterEventHotKey failed (\(status))") }
    }

    deinit {
        if let ref { UnregisterEventHotKey(ref) }
        Hotkey.callbacks[id] = nil
    }

    private static func installHandlerIfNeeded() {
        guard !handlerInstalled else { return }
        handlerInstalled = true
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKeyID = EventHotKeyID()
            GetEventParameter(event,
                              EventParamName(kEventParamDirectObject),
                              EventParamType(typeEventHotKeyID),
                              nil,
                              MemoryLayout<EventHotKeyID>.size,
                              nil,
                              &hotKeyID)
            if let cb = Hotkey.callbacks[hotKeyID.id] {
                Task { @MainActor in cb() }
            }
            return noErr
        }, 1, &spec, nil, nil)
    }
}
