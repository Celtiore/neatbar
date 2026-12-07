import AppKit

/// Symbole de la barre des menus : une chope, vide quand les apps sont masquées, pleine quand elles sont affichées.
/// Image « modèle » : macOS la colore selon la barre (claire, sombre, écran inactif).
enum MugIcon {
    static func image(full: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 20, height: 20), flipped: true) { _ in
            NSColor.black.set()
            let body = NSBezierPath(roundedRect: NSRect(x: 3, y: 5.5, width: 10, height: 12.5), xRadius: 2, yRadius: 2)
            body.lineWidth = 1.5
            body.stroke()
            let handle = NSBezierPath()
            handle.appendArc(withCenter: NSPoint(x: 13, y: 11.5), radius: 3.4, startAngle: -90, endAngle: 90)
            handle.lineWidth = 1.5
            handle.stroke()
            for (x, y, r) in [(5.0, 4.6, 2.1), (8.4, 3.4, 2.6), (11.4, 4.6, 1.9)] {
                NSBezierPath(ovalIn: NSRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)).fill()
            }
            if full { NSBezierPath(roundedRect: NSRect(x: 5, y: 8.5, width: 6, height: 7.5), xRadius: 1, yRadius: 1).fill() }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "NeatBar"
        return image
    }
}
