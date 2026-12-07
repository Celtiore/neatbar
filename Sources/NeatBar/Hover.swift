import AppKit

/// « Afficher au survol » : le pointeur posé sur la zone des icônes ouvre, le quitter referme.
struct Hover {
    enum Action: Equatable { case open, leave }

    private var ticksInside = 0, ticksOutside = 0
    /// Une seule ouverture par passage : refermer à la main ne doit pas rouvrir sous le pointeur.
    private var armed = true
    private var left = true

    /// À appeler à intervalle régulier. `inPanel` : sur le panneau ouvert, qui prolonge la zone sans l'ouvrir.
    mutating func update(inZone: Bool, inPanel: Bool) -> Action? {
        if inZone || inPanel {
            ticksOutside = 0
            ticksInside += 1
            guard inZone, armed, ticksInside >= 2 else { return nil }
            armed = false
            left = false
            return .open
        }
        ticksInside = 0
        ticksOutside += 1
        guard ticksOutside >= 3 else { return nil }
        armed = true
        guard !left else { return nil }
        left = true
        return .leave
    }

    /// Moitié droite de la barre des menus : à gauche, les menus de l'app active ne doivent rien déclencher.
    static func isInZone(_ point: NSPoint, frame: NSRect, visibleFrame: NSRect) -> Bool {
        NSMouseInRect(point, frame, false) && point.y > visibleFrame.maxY && point.x >= frame.midX
    }

    static var pointerInZone: Bool {
        let point = NSEvent.mouseLocation
        return NSScreen.screens.contains { isInZone(point, frame: $0.frame, visibleFrame: $0.visibleFrame) }
    }
}
