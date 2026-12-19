import AppKit

// Opens a PNG into the editor without telling the view, and checks that the view notices
// (Observation tracking in updateLayer) and refits the new document size.
let editor = Editor(width: 800, height: 600)
let view = CanvasNSView(editor: editor)
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 400), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = view
view.frame = NSRect(x: 0, y: 0, width: 600, height: 400)
window.orderFront(nil)
RunLoop.main.run(until: Date().addingTimeInterval(0.3))
print("needsDisplay before open:", view.needsDisplay)
try editor.open(URL(fileURLWithPath: CommandLine.arguments[1]))
print("needsDisplay right after open:", view.needsDisplay)
RunLoop.main.run(until: Date().addingTimeInterval(0.3))
print("needsDisplay after run loop:", view.needsDisplay, "document:", editor.bitmap.width, "×", editor.bitmap.height)
view.displayIfNeeded()
let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
view.cacheDisplay(in: view.bounds, to: rep)
try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
try editor.save(to: URL(fileURLWithPath: CommandLine.arguments[3]))
print("saved, fileURL:", editor.fileURL!.lastPathComponent)
