import AppKit

/// Menu bar icon: a keyboard with a lock in its corner, closed when locked and open when unlocked.
func statusIcon(locked: Bool) -> NSImage {
    // Drawn on a grid measured from the top-left, then scaled down to the menu bar.
    // Both states use the same size, so the menu bar doesn't shift when toggling.
    let grid = NSRect(x: 49, y: 122, width: 536, height: 427)
    let height: CGFloat = 17
    let scale = height / grid.height
    let size = NSSize(width: ceil(grid.width * scale), height: height)

    let image = NSImage(size: size, flipped: true) { _ in
        let transform = NSAffineTransform()
        transform.scale(by: scale)
        transform.translateX(by: -grid.minX, yBy: -grid.minY)
        transform.concat()
        NSColor.black.set()

        func stroke(_ draw: (NSBezierPath) -> Void) {
            let path = NSBezierPath()
            path.lineWidth = 38
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            draw(path)
            path.stroke()
        }
        func point(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: x, y: y) }

        // Keyboard outline, left open where the lock sits.
        stroke { path in
            path.move(to: point(530, locked ? 308 : 280))
            path.appendArc(from: point(530, 141), to: point(68, 141), radius: 24)
            path.appendArc(from: point(68, 141), to: point(68, 453), radius: 24)
            path.appendArc(from: point(68, 453), to: point(343, 453), radius: 24)
            path.line(to: point(343, 453))
        }

        // Keys and space bar.
        for x in [144, 222, 299, 376, 453] as [CGFloat] {
            for y in [220, 297] as [CGFloat] {
                NSBezierPath(ovalIn: NSRect(x: x - 21, y: y - 21, width: 42, height: 42)).fill()
            }
        }
        stroke { path in
            path.move(to: point(205, 376))
            path.line(to: point(353, 376))
        }

        // Lock body and shackle. Unlocked, the shackle swings out to the right.
        NSBezierPath(roundedRect: NSRect(x: 395, y: 420, width: 154, height: 128),
                     xRadius: 30, yRadius: 30).fill()
        stroke { path in
            let left: CGFloat = locked ? 441 : 503
            path.move(to: point(left, 430))
            path.line(to: point(left, 392))
            path.appendArc(withCenter: point(left + 31, 392), radius: 31,
                           startAngle: 180, endAngle: 360)
            path.line(to: point(left + 62, locked ? 430 : 400))
        }
        return true
    }
    image.isTemplate = true // follows the light or dark menu bar
    image.accessibilityDescription = locked ? "Keyboard locked" : "Keyboard unlocked"
    return image
}
