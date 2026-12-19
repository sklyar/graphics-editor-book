import AppKit
import ImageIO
import UniformTypeIdentifiers

// Replays a fast mouse stroke on a small canvas through CanvasNSView and saves the bitmap as PNG.
// Mouse samples along a wave are far apart, like a fast hand movement at 60 events per second.
let w = 160, h = 80
let editor = Editor(width: w, height: h)
let view = CanvasNSView(editor: editor)
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: w, height: h), styleMask: [], backing: .buffered, defer: false)
window.contentView = view
view.frame = NSRect(x: 0, y: 0, width: w, height: h)

func event(_ type: NSEvent.EventType, _ x: Double, _ y: Double) -> NSEvent {
    NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: Double(h) - y), modifierFlags: [], timestamp: 0,
                       windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
}
var points: [(Double, Double)] = []
var x = 8.0
var speed = 2.0
while x < Double(w) - 8 {
    points.append((x, 40 + 25 * sin(x / 22)))
    x += speed
    speed = min(speed * 1.18, 14)   // the hand accelerates
}
view.mouseDown(with: event(.leftMouseDown, points[0].0, points[0].1))
for p in points.dropFirst() { view.mouseDragged(with: event(.leftMouseDragged, p.0, p.1)) }
view.mouseUp(with: event(.leftMouseUp, points.last!.0, points.last!.1))

let image = editor.bitmap.makeCGImage()!
let url = URL(fileURLWithPath: CommandLine.arguments[1])
let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, image, nil)
_ = CGImageDestinationFinalize(dest)
print("saved \(url.lastPathComponent), \(points.count) mouse events")
