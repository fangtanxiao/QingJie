import AppKit

/// A tiny custom template image for the menu bar: four viewfinder corners and a dot.
enum StatusIcon {
    static func make() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            let margin: CGFloat = 2.9
            let arm: CGFloat = 4.2
            let maxX = size.width - margin
            let maxY = size.height - margin

            NSColor.black.setStroke()
            let path = NSBezierPath()
            path.lineWidth = 1.75
            path.lineCapStyle = .round
            path.lineJoinStyle = .round

            // Top-left corner
            path.move(to: NSPoint(x: margin, y: maxY - arm))
            path.line(to: NSPoint(x: margin, y: maxY))
            path.line(to: NSPoint(x: margin + arm, y: maxY))
            // Top-right corner
            path.move(to: NSPoint(x: maxX - arm, y: maxY))
            path.line(to: NSPoint(x: maxX, y: maxY))
            path.line(to: NSPoint(x: maxX, y: maxY - arm))
            // Bottom-right corner
            path.move(to: NSPoint(x: maxX, y: margin + arm))
            path.line(to: NSPoint(x: maxX, y: margin))
            path.line(to: NSPoint(x: maxX - arm, y: margin))
            // Bottom-left corner
            path.move(to: NSPoint(x: margin + arm, y: margin))
            path.line(to: NSPoint(x: margin, y: margin))
            path.line(to: NSPoint(x: margin, y: margin + arm))
            path.stroke()

            NSColor.black.setFill()
            NSBezierPath(ovalIn: NSRect(x: 7.4, y: 7.4, width: 3.2, height: 3.2)).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "轻截"
        return image
    }
}
