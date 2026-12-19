import AppKit

// Proves that the canvas follows the @Observable editor by itself: after editor.open(...) we only
// spin the run loop (no needsDisplay, no display calls) and then look at the image sublayer:
// its contents must be a CGImage of the new size, and its frame must be refit to the new aspect.
// Usage: tools/harness/run.sh ch05 tools/harness/ch05-open.swift <png to open> <png to save>
let editor = Editor(width: 800, height: 600)
let view = CanvasNSView(editor: editor)
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 400), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = view
view.frame = NSRect(x: 0, y: 0, width: 600, height: 400)
window.orderFront(nil)

func spin() { RunLoop.main.run(until: Date().addingTimeInterval(0.3)) }

func describeImageLayer() -> String {
    guard let layer = view.layer?.sublayers?.first else { return "no image layer" }
    let contents = layer.contents.map { $0 as! CGImage }
    let size = contents.map { "\($0.width)×\($0.height)" } ?? "nil"
    return "contents \(size), frame \(layer.frame)"
}

spin()
print("before open:", describeImageLayer())
try editor.open(URL(fileURLWithPath: CommandLine.arguments[1]))
print("right after open (no display yet):", describeImageLayer())
spin()
let after = describeImageLayer()
print("after run loop only:", after)
let image = view.layer!.sublayers!.first!.contents as! CGImage
let frame = view.layer!.sublayers!.first!.frame
let ok = image.width == editor.bitmap.width && image.height == editor.bitmap.height
    && abs(frame.width / frame.height - Double(image.width) / Double(image.height)) < 0.01
print(ok ? "OK: the canvas redrew and refit by itself" : "FAIL: the canvas did not follow the editor")

try editor.save(to: URL(fileURLWithPath: CommandLine.arguments[2]))
print("saved; fileURL:", editor.fileURL!.lastPathComponent, "suggestedName:", editor.suggestedName)
