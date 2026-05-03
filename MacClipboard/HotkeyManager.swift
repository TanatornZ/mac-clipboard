import Carbon

/// Registers a single application-wide global hotkey using the Carbon Event Manager.
///
/// Usage:
/// ```swift
/// HotkeyManager.shared.register(keyCode: UInt32(kVK_ANSI_V),
///                               modifiers: UInt32(cmdKey | shiftKey)) {
///     // called on the main thread when ⌘⇧V is pressed globally
/// }
/// ```
final class HotkeyManager {

    // MARK: - Singleton

    static let shared = HotkeyManager()

    // MARK: - Private State

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    var handler: (() -> Void)?

    private init() {}

    deinit {
        unregister()
    }

    // MARK: - Registration

    /// Registers a global hotkey that fires `handler` whenever `keyCode` +
    /// `modifiers` is pressed, regardless of which application is frontmost.
    ///
    /// - Parameters:
    ///   - keyCode:   Carbon virtual key code  (e.g. `kVK_ANSI_V` = 9).
    ///   - modifiers: Carbon modifier bitmask  (e.g. `cmdKey | shiftKey`).
    ///   - handler:   Closure invoked on every key-down event for this hotkey.
    func register(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        unregister() // tear down any previously registered hotkey first
        self.handler = handler

        // Describe the event we want to receive.
        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        // Pass `self` as opaque user-data so the C callback can call back into Swift.
        let selfPtr = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        // Install the Carbon event handler.  The closure is non-capturing and
        // therefore implicitly @convention(c)-compatible.
        InstallEventHandler(
            GetApplicationEventTarget(),
            { (_, _, userData) -> OSStatus in
                guard let ptr = userData else { return 0 }
                let mgr = Unmanaged<HotkeyManager>.fromOpaque(ptr).takeUnretainedValue()
                mgr.handler?()
                return 0
            },
            1,
            &eventSpec,
            selfPtr,
            &eventHandlerRef
        )

        // Register the actual key combination. Signature "MCLP" is an arbitrary
        // four-byte application tag required by the Carbon API.
        var hotKeyID = EventHotKeyID(signature: OSType(0x4D434C50), id: 1)
        RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    // MARK: - Unregistration

    func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
        if let ref = eventHandlerRef {
            RemoveEventHandler(ref)
            eventHandlerRef = nil
        }
        handler = nil
    }
}
