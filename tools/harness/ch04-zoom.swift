import AppKit
import ImageIO
import UniformTypeIdentifiers

// Fits an 800x600 document into a 600x400 view, draws a line, then zooms in with a synthetic
// ⌘-scroll event and saves the view at both zoom levels.
let w = 600.0, h = 400.0
let editor = Editor(width: 800, height: 600)
let view = CanvasNSView(editor: editor)
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: w, height: h), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = view
view.frame = NSRect(x: 0, y: 0, width: w, height: h)

func save(_ name: String) {
    view.displayIfNeeded()
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    let url = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(name)
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
    print("saved", name, rep.pixelsWide, rep.pixelsHigh)
}
func mouse(_ type: NSEvent.EventType, _ x: Double, _ y: Double) -> NSEvent {
    NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: h - y), modifierFlags: [], timestamp: 0,
                       windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
}
view.displayIfNeeded()  // first layout: fit
// A line from near the top-left of the document to its center, in view coordinates.
view.mouseDown(with: mouse(.leftMouseDown, 40, 40))
view.mouseDragged(with: mouse(.leftMouseDragged, 300, 200))
view.mouseUp(with: mouse(.leftMouseUp, 300, 200))
print("black pixels:", (0..<600).flatMap { y in (0..<800).map { (x: $0, y: y) } }.filter { editor.bitmap[$0.x, $0.y] == .black }.count)
save("fit.png")
// ⌘-scroll: 20 "lines" zoom by 1.01^200 ≈ 7.3 around the end of the line, view point (300, 200).
let target = NSPoint(x: 300, y: 200)
func scrollEvent(at screen: CGPoint) -> NSEvent {
    let cg = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: 20, wheel2: 0, wheel3: 0)!
    cg.flags = .maskCommand
    cg.location = screen
    return NSEvent(cgEvent: cg)!
}
// CGEvent locations are global (origin top-left of the main screen). The offscreen window's
// position is not known exactly, so correct the location once by the observed error.
let inWindow = view.convert(target, to: nil)
let onScreen = window.convertPoint(toScreen: inWindow)
var location = CGPoint(x: onScreen.x, y: NSScreen.screens[0].frame.height - onScreen.y)
let seen = view.convert(scrollEvent(at: location).locationInWindow, from: nil)
location.x += target.x - seen.x
location.y += seen.y - target.y
let scroll = scrollEvent(at: location)
print("anchor in view:", view.convert(scroll.locationInWindow, from: nil))
view.scrollWheel(with: scroll)
save("zoomed.png")
// Zoom is 1.2 · 1.01^200 ≈ 8.80 screen pixels = 4.40 points per document pixel. A click 3.5
// document pixels right of the anchor must paint document pixel (403, 300).
let pointsPerPixel = 1.2 * pow(1.01, 200) / 2
view.mouseDown(with: mouse(.leftMouseDown, 300 + pointsPerPixel * 3.5, 200))
view.mouseUp(with: mouse(.leftMouseUp, 300 + pointsPerPixel * 3.5, 200))
print("pixel (403, 300) painted:", editor.bitmap[403, 300] == .black, "(404, 300):", editor.bitmap[404, 300] == .black)
