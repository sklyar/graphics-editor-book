import AppKit

// Draws three dots with synthetic mouse events and saves the canvas view as PNG.
let editor = Editor(width: 64, height: 48)
let view = CanvasNSView(editor: editor)
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 64, height: 48), styleMask: [], backing: .buffered, defer: false)
window.contentView = view
view.frame = NSRect(x: 0, y: 0, width: 64, height: 48)

func click(_ x: CGFloat, _ yFromTop: CGFloat) {
    // Window coordinates have y up from the bottom.
    let p = NSPoint(x: x, y: 48 - yFromTop)
    let e = NSEvent.mouseEvent(with: .leftMouseDown, location: p, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
    view.mouseDown(with: e)
}
click(2.5, 2.5)    // near top-left
click(60.5, 2.5)   // near top-right
click(2.5, 45.5)   // near bottom-left
print("pixels:", [(2, 2), (60, 2), (2, 45)].map { editor.bitmap[$0.0, $0.1] == .black })
view.displayIfNeeded()
let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
view.cacheDisplay(in: view.bounds, to: rep)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("saved", rep.pixelsWide, rep.pixelsHigh)
