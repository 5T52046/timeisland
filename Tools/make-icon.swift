import AppKit

let S: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(S), pixelsHigh: Int(S),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                           isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

let inset: CGFloat = 88
let rect = NSRect(x: inset, y: inset, width: S - inset * 2, height: S - inset * 2)
let bg = NSBezierPath(roundedRect: rect, xRadius: rect.width * 0.2237,
                      yRadius: rect.width * 0.2237)
NSGradient(colors: [
    NSColor(calibratedRed: 0.145, green: 0.145, blue: 0.175, alpha: 1),
    NSColor(calibratedRed: 0.035, green: 0.035, blue: 0.048, alpha: 1),
])!.draw(in: bg, angle: -90)
NSColor(white: 1, alpha: 0.10).setStroke()
bg.lineWidth = 3
bg.stroke()

let r: CGFloat = 268
let center = NSPoint(x: S / 2, y: S / 2)
let track = NSBezierPath(ovalIn: NSRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
NSColor(white: 1, alpha: 0.15).setStroke()
track.lineWidth = 44
track.stroke()

let arc = NSBezierPath()
arc.appendArc(withCenter: center, radius: r, startAngle: 90, endAngle: 90 - 360 * 0.72, clockwise: true)
arc.lineWidth = 44
arc.lineCapStyle = .round
NSColor(calibratedRed: 1.0, green: 0.586, blue: 0.165, alpha: 1).setStroke()
arc.stroke()

let faceR: CGFloat = 132
let face = NSBezierPath(ovalIn: NSRect(x: center.x - faceR, y: center.y - faceR, width: faceR * 2, height: faceR * 2))
NSColor.white.setFill()
face.fill()

let ink = NSColor(calibratedRed: 0.05, green: 0.05, blue: 0.07, alpha: 1)
ink.setStroke()
let hour = NSBezierPath()
hour.move(to: NSPoint(x: center.x, y: center.y + 18))
hour.line(to: NSPoint(x: center.x, y: center.y + 82))
hour.lineWidth = 20
hour.lineCapStyle = .round
hour.stroke()
let minute = NSBezierPath()
minute.move(to: NSPoint(x: center.x + 14, y: center.y + 6))
minute.line(to: NSPoint(x: center.x + 64, y: center.y - 40))
minute.lineWidth = 20
minute.lineCapStyle = .round
minute.stroke()
ink.setFill()
NSBezierPath(ovalIn: NSRect(x: center.x - 13, y: center.y - 13, width: 26, height: 26)).fill()

NSGraphicsContext.restoreGraphicsState()
let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: "/tmp/icon-1024.png"))
print("wrote /tmp/icon-1024.png")
