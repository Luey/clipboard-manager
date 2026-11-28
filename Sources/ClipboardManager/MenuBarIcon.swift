import AppKit

/// Monochrome "clipboard clock" for the menu bar, matching the app icon.
/// It's a template image, so macOS tints it for light/dark menu bars.
enum MenuBarIcon {
    static func make() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            NSColor.black.set()

            // Clipboard outline, clip and two text lines.
            let board = NSBezierPath(roundedRect: NSRect(x: 2.75, y: 3.25, width: 10.5, height: 12.5),
                                     xRadius: 2, yRadius: 2)
            board.lineWidth = 1.5
            board.stroke()
            NSBezierPath(roundedRect: NSRect(x: 5.25, y: 1.5, width: 5.5, height: 3.5),
                         xRadius: 1.2, yRadius: 1.2).fill()
            NSBezierPath(roundedRect: NSRect(x: 5.5, y: 7.25, width: 5, height: 1.4),
                         xRadius: 0.7, yRadius: 0.7).fill()
            NSBezierPath(roundedRect: NSRect(x: 5.5, y: 10.25, width: 2.5, height: 1.4),
                         xRadius: 0.7, yRadius: 0.7).fill()

            // Cut a gap around the clock so it reads as a separate badge.
            ctx.setBlendMode(.clear)
            NSBezierPath(ovalIn: NSRect(x: 7.75, y: 7.75, width: 10.5, height: 10.5)).fill()
            ctx.setBlendMode(.normal)

            let center = NSPoint(x: 13, y: 13)
            let face = NSBezierPath(ovalIn: NSRect(x: center.x - 3.9, y: center.y - 3.9, width: 7.8, height: 7.8))
            face.lineWidth = 1.5
            face.stroke()
            let hands = NSBezierPath()
            hands.move(to: NSPoint(x: center.x, y: center.y - 2.2))
            hands.line(to: center)
            hands.line(to: NSPoint(x: center.x + 1.7, y: center.y + 1))
            hands.lineWidth = 1.2
            hands.lineCapStyle = .round
            hands.lineJoinStyle = .round
            hands.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Clipboard History"
        return image
    }
}
