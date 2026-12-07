// Icône de NeatBar en PNG 1024 px : swift make-icon.swift <sortie.png>.
// Une barre des menus : le chevron, deux icônes rangées (estompées), deux icônes visibles.
import AppKit

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

let body = NSRect(x: 100, y: 100, width: 824, height: 824)
let path = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowOffset = NSSize(width: 0, height: -14)
shadow.shadowBlurRadius = 28
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
shadow.set()
color(0x12707C).setFill()
path.fill()
NSGraphicsContext.restoreGraphicsState()
NSGraphicsContext.saveGraphicsState()
path.addClip()
NSGradient(starting: color(0x34C7B5), ending: color(0x12707C))!.draw(in: body, angle: -90)
NSGraphicsContext.restoreGraphicsState()

color(0xFFFFFF).setFill()
NSBezierPath(roundedRect: NSRect(x: 170, y: 417, width: 684, height: 190), xRadius: 95, yRadius: 95).fill()

let chevron = NSBezierPath()
chevron.move(to: NSPoint(x: 300, y: 552))
chevron.line(to: NSPoint(x: 255, y: 512))
chevron.line(to: NSPoint(x: 300, y: 472))
chevron.lineWidth = 34
chevron.lineCapStyle = .round
chevron.lineJoinStyle = .round
color(0x12707C).setStroke()
chevron.stroke()

func dot(_ x: CGFloat, _ radius: CGFloat, _ fill: NSColor) {
    fill.setFill()
    NSBezierPath(ovalIn: NSRect(x: x - radius, y: 512 - radius, width: 2 * radius, height: 2 * radius)).fill()
}
dot(420, 34, color(0x12707C, 0.22))
dot(520, 34, color(0x12707C, 0.22))
dot(650, 46, color(0x12707C))
dot(765, 46, color(0xF29F05))

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
