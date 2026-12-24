import AppKit

/// Decides what happens to each keyboard event. Kept separate from the UI so it can be tested.
struct KeyFilter {
    enum Action: Equatable { case pass, swallow, toggle }

    static let hotKeyCode: Int64 = 37 // "L"
    static let hotKeyFlags: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand]
    static let modifierMask: CGEventFlags = [
        .maskControl, .maskAlternate, .maskCommand, .maskShift, .maskAlphaShift, .maskSecondaryFn,
    ]
    /// Raw type of media, brightness and volume key events (NX_SYSDEFINED).
    static let systemDefined: UInt32 = 14

    var locked = false
    /// Modifiers the rest of the system currently believes are held down.
    private var seenFlags: CGEventFlags = []

    mutating func handle(type: CGEventType, event: CGEvent) -> Action {
        let flags = event.flags.intersection(Self.modifierMask)

        if type == .keyDown,
           event.getIntegerValueField(.keyboardEventKeycode) == Self.hotKeyCode,
           flags.subtracting([.maskAlphaShift, .maskSecondaryFn]) == Self.hotKeyFlags {
            return event.getIntegerValueField(.keyboardEventAutorepeat) == 0 ? .toggle : .swallow
        }

        guard locked else {
            if type == .flagsChanged { seenFlags = flags }
            return .pass
        }

        switch type {
        case .keyDown:
            return .swallow
        case .keyUp:
            // A release types nothing, and passing it avoids keys stuck "down".
            return .pass
        case .flagsChanged:
            // Let modifiers be released, never newly pressed.
            guard flags.isSubset(of: seenFlags) else { return .swallow }
            seenFlags = flags
            return .pass
        default:
            if type.rawValue == Self.systemDefined {
                // Subtype 8 is the special keys; other subtypes are unrelated system events.
                return NSEvent(cgEvent: event)?.subtype.rawValue == 8 ? .swallow : .pass
            }
            return .pass
        }
    }
}
