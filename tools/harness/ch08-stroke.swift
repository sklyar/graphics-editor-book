import AppKit
import Metal
import QuartzCore
import Raster

// Chapter 8: brush strokes through the stroke buffer, the eraser, and undo/redo through the
// window's UndoManager. Renders with CARenderer (see ch06-alpha.swift).
// Usage: tools/harness/run.sh ch08 tools/harness/ch08-stroke.swift <out dir>
// Writes strokes.png (the chapter 7 rows again, now smooth and even) and eraser.png.
let outDir = URL(fileURLWithPath: CommandLine.arguments[1])

/// A canvas view in an offscreen window, with helpers to send mouse strokes in view coordinates.
struct Canvas {
    let editor: Editor
    let view: CanvasNSView
    let window: NSWindow
    let size: CGSize

    init(document: (Int, Int), view size: CGSize) {
        editor = Editor(width: document.0, height: document.1)
        view = CanvasNSView(editor: editor)
        window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = view
        view.frame = NSRect(origin: .zero, size: size)
        self.size = size
        view.displayIfNeeded()
    }

    func mouse(_ type: NSEvent.EventType, _ p: (Double, Double)) -> NSEvent {
        NSEvent.mouseEvent(with: type, location: NSPoint(x: p.0, y: size.height - p.1), modifierFlags: [], timestamp: 0,
                           windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
    }

    func stroke(_ points: [(Double, Double)], opacity: Float = 1) {
        editor.opacity = opacity
        view.mouseDown(with: mouse(.leftMouseDown, points[0]))
        for p in points.dropFirst() { view.mouseDragged(with: mouse(.leftMouseDragged, p)) }
        view.mouseUp(with: mouse(.leftMouseUp, points.last!))
        // UndoManager closes an undo group when the run loop turns; in the app every mouseUp is
        // its own event, here we turn the run loop by hand so each stroke is its own undo step.
        RunLoop.main.run(until: Date().addingTimeInterval(0.02))
    }

    /// Renders the canvas layers at 2× with CARenderer and saves a PNG.
    func render(to name: String) {
        view.needsDisplay = true
        view.displayIfNeeded()
        let device = MTLCreateSystemDefaultDevice()!
        let scale = 2
        let pw = Int(size.width) * scale, ph = Int(size.height) * scale
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: pw, height: ph, mipmapped: false)
        desc.usage = [.renderTarget, .shaderRead, .shaderWrite]
        desc.storageMode = .shared
        let texture = device.makeTexture(descriptor: desc)!
        let queue = device.makeCommandQueue()!
        let renderer = CARenderer(mtlTexture: texture, options: [kCARendererMetalCommandQueue: queue])
        // AppKit's backing layer does not render here, so move the canvas sublayers to a plain
        // root layer, flipped like the view. sublayerTransform scales around the anchor point,
        // so put it in the corner.
        let root = CALayer()
        root.anchorPoint = .zero
        root.frame = CGRect(x: 0, y: 0, width: pw, height: ph)
        root.backgroundColor = view.layer!.backgroundColor
        root.isGeometryFlipped = true
        for sublayer in view.layer!.sublayers ?? [] {
            sublayer.removeFromSuperlayer()
            root.addSublayer(sublayer)
        }
        root.sublayerTransform = CATransform3DMakeScale(CGFloat(scale), CGFloat(scale), 1)
        renderer.layer = root
        renderer.bounds = CGRect(x: 0, y: 0, width: pw, height: ph)
        CATransaction.flush()
        renderer.beginFrame(atTime: CACurrentMediaTime(), timeStamp: nil)
        renderer.addUpdate(renderer.bounds)
        renderer.render()
        renderer.endFrame()
        let commands = queue.makeCommandBuffer()!
        commands.commit()
        commands.waitUntilCompleted()
        var bytes = [UInt8](repeating: 0, count: pw * ph * 4)
        texture.getBytes(&bytes, bytesPerRow: pw * 4, from: MTLRegionMake2D(0, 0, pw, ph), mipmapLevel: 0)
        let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
        // The texture is BGRA in memory: 32-bit little-endian words with alpha first.
        let rendered = CGImage(width: pw, height: ph, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: pw * 4, space: srgb,
                               bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                               provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
        // Core Animation's origin is bottom-left, texture row 0 is the top: flip rows when saving.
        let flipped = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        flipped.translateBy(x: 0, y: CGFloat(ph))
        flipped.scaleBy(x: 1, y: -1)
        flipped.draw(rendered, in: CGRect(x: 0, y: 0, width: pw, height: ph))
        try! NSBitmapImageRep(cgImage: flipped.makeImage()!).representation(using: .png, properties: [:])!
            .write(to: outDir.appendingPathComponent(name))
        print("saved", name, pw, "×", ph)
    }
}

// The same drags as in chapter 7's strokes.png.
let strokes = Canvas(document: (240, 120), view: CGSize(width: 480, height: 260))
let scale = min(440.0 / 240, 220.0 / 120)
func view(_ x: Double, _ y: Double) -> (Double, Double) {
    ((480 - 240 * scale) / 2 + x * scale, (260 - 120 * scale) / 2 + y * scale)
}
func drag(y: Double, step: Double) -> [(Double, Double)] {
    stride(from: 20.0, through: 220, by: step).map { view($0, y + sin($0 / 25) * 6) }
}
strokes.editor.brushSize = 16
strokes.editor.hardness = 1
strokes.stroke(drag(y: 20, step: 22))
strokes.stroke(drag(y: 46, step: 2))
strokes.editor.hardness = 0.2
strokes.stroke(drag(y: 72, step: 2))
strokes.stroke(drag(y: 98, step: 3), opacity: 0.3)
print("alpha in the middle of the 30% stroke:", strokes.editor.bitmap[120, Int(98 + sin(120.0 / 25) * 6)].a)

// Undo and redo through the view's undo manager (the window's), as the Edit menu would do.
// UndoManager groups registrations by event and closes the group when the run loop turns; in the
// app mouseUp is an event, here we turn the run loop by hand.
RunLoop.main.run(until: Date().addingTimeInterval(0.1))
let undo = strokes.view.undoManager!
print("editor got the window's undo manager:", strokes.editor.undoManager != nil && strokes.editor.undoManager === undo)
let finished = strokes.editor.bitmap
print("undo steps registered:", undo.canUndo, "action name:", undo.undoActionName)
undo.undo()
RunLoop.main.run(until: Date().addingTimeInterval(0.02))
let afterUndo = strokes.editor.bitmap
undo.redo()
print("undo removed the last stroke:", afterUndo != finished, "— its row is clear again:", afterUndo[120, Int(98 + sin(120.0 / 25) * 6)].a == 0,
      "— the stroke above stays:", afterUndo[120, Int(72 + sin(120.0 / 25) * 6)].a > 0.9)
print("redo brought it back exactly:", strokes.editor.bitmap == finished)
strokes.render(to: "strokes.png")

// Eraser: an opaque blue area, erased with a hard brush at 100% and a soft one at 50%, and a brush
// stroke with flow 0.2 that crosses itself.
let erase = Canvas(document: (240, 120), view: CGSize(width: 480, height: 260))
erase.editor.color = RGBA(r: 0.2, g: 0.4, b: 0.9)
erase.editor.brushSize = 60
erase.editor.hardness = 1
erase.stroke(stride(from: 20.0, through: 220, by: 4).map { view($0, 40) })
erase.editor.tool = .eraser
erase.editor.brushSize = 14
erase.stroke(stride(from: 30.0, through: 120, by: 3).map { view($0, 30) })
erase.editor.hardness = 0.2
erase.stroke(stride(from: 130.0, through: 210, by: 3).map { view($0, 30) }, opacity: 0.5)
erase.editor.tool = .brush
erase.editor.color = .black
erase.editor.hardness = 0.3
erase.editor.flow = 0.2
erase.editor.brushSize = 18
let loop: [(Double, Double)] = stride(from: 0.0, through: 3 * Double.pi, by: 0.05).map { t in
    let x: Double = 90 + 63 * cos(t) + 6 * t
    let y: Double = 92 + 16 * sin(t)
    return view(x, y)
}
erase.stroke(loop)
print("erased pixel (60, 30):", erase.editor.bitmap[60, 30], "half-erased (170, 30):", erase.editor.bitmap[170, 30])
erase.render(to: "eraser.png")
