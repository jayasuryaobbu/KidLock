import AppKit

/// Draws the filled part of a slider in blue. macOS greys out the standard fill in apps
/// that aren't "active", which a menu bar app never is.
final class BlueSliderCell: NSSliderCell {
    override func drawBar(inside rect: NSRect, flipped: Bool) {
        let bar = NSRect(x: rect.minX, y: rect.midY - 3, width: rect.width, height: 6)
        NSColor.quaternaryLabelColor.setFill()
        NSBezierPath(roundedRect: bar, xRadius: 3, yRadius: 3).fill()

        var filled = bar
        filled.size.width = max(bar.height, knobRect(flipped: flipped).midX - bar.minX)
        NSColor.systemBlue.setFill()
        NSBezierPath(roundedRect: filled, xRadius: 3, yRadius: 3).fill()
    }
}
