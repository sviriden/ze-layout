import AppKit

/// The app icon in one colour for the menu bar: a keyboard whose left and right Command are solid,
/// the other keys faded, and the dash of the Ze family above. Points are whole, so it stays sharp.
enum MenuBarIcon {
    static func image() -> NSImage {
        let image = NSImage(size: NSSize(width: 19, height: 18), flipped: false) { _ in
            func key(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) {
                NSBezierPath(roundedRect: NSRect(x: x, y: y, width: width, height: height), xRadius: 0.75, yRadius: 0.75).fill()
            }
            NSColor.black.withAlphaComponent(0.45).setFill()
            for row in 0..<2 {
                for column in 0..<5 {
                    key(CGFloat(column * 4), CGFloat(6 + row * 4), 3, 3)
                }
            }
            key(6, 0, 7, 5)

            NSColor.black.set()
            key(0, 0, 5, 5)
            key(14, 0, 5, 5)
            let dash = NSBezierPath()
            dash.move(to: NSPoint(x: 14, y: 14.9))
            dash.line(to: NSPoint(x: 16.2, y: 17.1))
            dash.lineWidth = 1.7
            dash.lineCapStyle = .round
            dash.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Ze Layout"
        return image
    }
}
