import Foundation

/// Reads and sets the built-in keyboard's backlight, from 0 (off) to 1 (brightest).
///
/// macOS has no public API for this, so it uses `KeyboardBrightnessClient` from the private
/// CoreBrightness framework. If a macOS update removes it, `init` returns nil.
struct KeyboardBacklight {
    private typealias CopyIDs = @convention(c) (AnyObject, Selector) -> Unmanaged<NSArray>?
    private typealias Get = @convention(c) (AnyObject, Selector, UInt64) -> Float
    private typealias Set = @convention(c) (AnyObject, Selector, Float, UInt64) -> Bool
    private typealias IsBuiltIn = @convention(c) (AnyObject, Selector, UInt64) -> Bool

    private static let getSelector = NSSelectorFromString("brightnessForKeyboard:")
    private static let setSelector = NSSelectorFromString("setBrightness:forKeyboard:")

    private let client: NSObject
    private let keyboard: UInt64

    init?() {
        let copyIDs = NSSelectorFromString("copyKeyboardBacklightIDs")
        let isBuiltIn = NSSelectorFromString("isKeyboardBuiltIn:")

        guard Bundle(path: "/System/Library/PrivateFrameworks/CoreBrightness.framework")?.load() == true,
              let type = NSClassFromString("KeyboardBrightnessClient") as? NSObject.Type else { return nil }
        let client = type.init()
        guard [copyIDs, isBuiltIn, Self.getSelector, Self.setSelector]
                .allSatisfy({ client.responds(to: $0) }) else { return nil }

        let list = unsafeBitCast(client.method(for: copyIDs), to: CopyIDs.self)(client, copyIDs)
        let ids = (list?.takeRetainedValue() as? [NSNumber] ?? []).map(\.uint64Value)
        let builtIn = unsafeBitCast(client.method(for: isBuiltIn), to: IsBuiltIn.self)
        guard let keyboard = ids.first(where: { builtIn(client, isBuiltIn, $0) }) ?? ids.first else { return nil }

        self.client = client
        self.keyboard = keyboard
    }

    var brightness: Float {
        get {
            let get = unsafeBitCast(client.method(for: Self.getSelector), to: Get.self)
            return get(client, Self.getSelector, keyboard)
        }
        nonmutating set {
            let set = unsafeBitCast(client.method(for: Self.setSelector), to: Set.self)
            _ = set(client, Self.setSelector, min(max(newValue, 0), 1), keyboard)
        }
    }
}
