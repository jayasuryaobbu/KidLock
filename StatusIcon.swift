import AppKit

/// Menu bar icon: a keyboard with a closed lock when locked, an open lock when unlocked.
func statusIcon(locked: Bool) -> NSImage {
    func symbol(_ name: String, size: CGFloat) -> NSImage {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)!
            .withSymbolConfiguration(.init(pointSize: size, weight: .medium))!
    }
    let keyboard = symbol("keyboard", size: 14)
    let lock = symbol(locked ? "lock.fill" : "lock.open.fill", size: 11)
    let gap: CGFloat = 2
    // Same width in both states, so the menu bar doesn't shift when toggling.
    let lockSpace = max(symbol("lock.fill", size: 11).size.width,
                        symbol("lock.open.fill", size: 11).size.width)
    let size = NSSize(width: ceil(keyboard.size.width + gap + lockSpace), height: 18)

    let image = NSImage(size: size, flipped: false) { _ in
        keyboard.draw(in: NSRect(origin: NSPoint(x: 0, y: (size.height - keyboard.size.height) / 2),
                                 size: keyboard.size))
        lock.draw(in: NSRect(origin: NSPoint(x: keyboard.size.width + gap,
                                             y: (size.height - lock.size.height) / 2),
                             size: lock.size))
        return true
    }
    image.isTemplate = true // follows the light or dark menu bar
    image.accessibilityDescription = locked ? "Keyboard locked" : "Keyboard unlocked"
    return image
}
