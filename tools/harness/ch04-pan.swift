import AppKit

// Pans the fitted document 50 points down with a synthetic (non-precise) scroll event and saves the
// view. In a flipped view the document must move down: its top edge from 20 to 70 points.
let w = 600.0, h = 400.0
let editor = Editor(width: 800, height: 600)
let view = CanvasNSView(editor: editor)
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: w, height: h), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = view
view.frame = NSRect(x: 0, y: 0, width: w, height: h)
view.displayIfNeeded()
let cg = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: 5, wheel2: 0, wheel3: 0)!
let scroll = NSEvent(cgEvent: cg)!
print("precise:", scroll.hasPreciseScrollingDeltas, "deltaY:", scroll.scrollingDeltaY)
view.scrollWheel(with: scroll)
view.displayIfNeeded()
let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
view.cacheDisplay(in: view.bounds, to: rep)
// Find the first white row in the middle column (device pixels; scale 2).
for y in 0..<rep.pixelsHigh {
    if let c = rep.colorAt(x: rep.pixelsWide / 2, y: y), c.brightnessComponent > 0.99 {
        print("document top edge at device row \(y) = \(Double(y) / 2) points from the top")
        break
    }
}
