import AppKit

// Checks the canvas layer setup: the layer exists after init, keeps the nearest filter,
// and gets a CGImage of the bitmap size after a display pass.
let editor = Editor(width: 64, height: 48)
let view = CanvasNSView(editor: editor)
print("layer after init:", view.layer != nil)
print("magnificationFilter:", view.layer?.magnificationFilter.rawValue ?? "nil")
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 64, height: 48), styleMask: [], backing: .buffered, defer: false)
window.contentView = view
view.needsDisplay = true
view.displayIfNeeded()
print("magnificationFilter after display:", view.layer?.magnificationFilter.rawValue ?? "nil")
print("redraw policy onSetNeedsDisplay:", view.layerContentsRedrawPolicy == .onSetNeedsDisplay)
if let image = view.layer?.contents {
    let cg = image as! CGImage
    print("contents:", cg.width, "x", cg.height)
}
print("backingScaleFactor:", window.backingScaleFactor)
print("Int(-0.3) =", Int(-0.3), " (-0.3).rounded(.down) =", (-0.3).rounded(.down))
