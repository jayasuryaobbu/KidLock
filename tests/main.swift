import AppKit

var failures = 0
func check(_ name: String, _ got: KeyFilter.Action, _ want: KeyFilter.Action) {
    if got != want { failures += 1 }
    print("\(got == want ? "ok  " : "FAIL") \(name)")
}

func key(_ code: CGKeyCode, down: Bool = true, flags: CGEventFlags = []) -> CGEvent {
    let e = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)!
    e.flags = flags
    return e
}

func special(subtype: Int16) -> CGEvent {
    NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: [], timestamp: 0,
                       windowNumber: 0, context: nil, subtype: subtype, data1: 0, data2: 0)!.cgEvent!
}

let hot = KeyFilter.hotKeyFlags
let sys = CGEventType(rawValue: KeyFilter.systemDefined)!
var f = KeyFilter()

check("unlocked: typing passes", f.handle(type: .keyDown, event: key(0)), .pass)
check("unlocked: shortcut toggles", f.handle(type: .keyDown, event: key(37, flags: hot)), .toggle)

// Lock while the shortcut's modifiers are still held.
_ = f.handle(type: .flagsChanged, event: key(55, flags: hot))
f.locked = true
check("locked: releasing a held modifier passes",
      f.handle(type: .flagsChanged, event: key(55, flags: [.maskControl])), .pass)
check("locked: releasing the last modifier passes", f.handle(type: .flagsChanged, event: key(59)), .pass)
check("locked: new modifier press blocked",
      f.handle(type: .flagsChanged, event: key(55, flags: .maskCommand)), .swallow)
check("locked: letter blocked", f.handle(type: .keyDown, event: key(0)), .swallow)
check("locked: Cmd-Q blocked", f.handle(type: .keyDown, event: key(12, flags: .maskCommand)), .swallow)
check("locked: plain L blocked", f.handle(type: .keyDown, event: key(37)), .swallow)
check("locked: shortcut plus Shift blocked",
      f.handle(type: .keyDown, event: key(37, flags: hot.union(.maskShift))), .swallow)
check("locked: media key blocked", f.handle(type: sys, event: special(subtype: 8)), .swallow)
check("locked: other system event passes", f.handle(type: sys, event: special(subtype: 7)), .pass)
check("locked: shortcut unlocks", f.handle(type: .keyDown, event: key(37, flags: hot)), .toggle)

let held = key(37, flags: hot)
held.setIntegerValueField(.keyboardEventAutorepeat, value: 1)
check("holding the shortcut doesn't flicker", f.handle(type: .keyDown, event: held), .swallow)

print(failures == 0 ? "All passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
