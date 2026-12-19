import AppKit
import Metal
import QuartzCore
import Raster
import RasterPlatform

// Chapter 9: the same strokes blended in sRGB codes and in linear light; the toggle round trip;
// the cost of encoding for the screen. Renders with CARenderer (see ch06-alpha.swift).
// Usage: tools/harness/run.sh ch09 tools/harness/ch09-gamma.swift <out dir>
// Writes codes.png and linear.png.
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

let scale = min(440.0 / 240, 220.0 / 120)
func view(_ x: Double, _ y: Double) -> (Double, Double) {
    ((480 - 240 * scale) / 2 + x * scale, (260 - 120 * scale) / 2 + y * scale)
}
func line(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double) -> [(Double, Double)] {
    (0...60).map { i in let t = Double(i) / 60; return view(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t) }
}

/// Paints the comparison picture: a white field, red and green soft strokes crossing at 60%,
/// pure blue at 50% over pure yellow (complementary lights: gray), thin hard black lines.
func paint(_ canvas: Canvas) {
    let editor = canvas.editor
    editor.color = .white
    editor.brushSize = 100
    editor.hardness = 1
    canvas.stroke(line(-20, 10, 260, 10))
    canvas.stroke(line(-20, 60, 260, 60))
    canvas.stroke(line(-20, 110, 260, 110))
    editor.brushSize = 34
    editor.hardness = 0.2
    editor.color = RGBA(r: 1, g: 0, b: 0)
    canvas.stroke(line(20, 25, 130, 25), opacity: 0.6)
    editor.color = RGBA(r: 0, g: 1, b: 0)
    canvas.stroke(line(75, 5, 75, 60), opacity: 0.6)
    editor.color = RGBA(r: 1, g: 1, b: 0)
    canvas.stroke(line(150, 20, 225, 20))
    editor.color = RGBA(r: 0, g: 0, b: 1)
    canvas.stroke(line(188, 0, 188, 60), opacity: 0.5)
    editor.color = .black
    editor.brushSize = 3
    editor.hardness = 1
    for i in 0..<6 {
        let x = 25.0 + Double(i) * 36
        canvas.stroke(line(x, 75, x + 24, 112))
    }
}

for (linear, name) in [(false, "codes.png"), (true, "linear.png")] {
    let canvas = Canvas(document: (240, 120), view: CGSize(width: 480, height: 260))
    canvas.editor.linearLight = linear
    paint(canvas)
    canvas.render(to: name)
    if linear {
        // The middle of the red/green crossing, in codes as the screen gets them.
        print("linear: crossing", canvas.editor.srgbBitmap[75, 25], "blue over yellow", canvas.editor.srgbBitmap[188, 20])
    } else {
        print("codes: crossing", canvas.editor.bitmap[75, 25], "blue over yellow", canvas.editor.bitmap[188, 20])
    }
}

// Toggle round trip: codes → light → codes keeps the picture.
let probe = Canvas(document: (240, 120), view: CGSize(width: 480, height: 260))
paint(probe)
let before = probe.editor.srgbBitmap
probe.editor.linearLight = false
probe.editor.linearLight = true
var worst: Float = 0
for y in 0..<120 { for x in 0..<240 {
    let a = before[x, y], b = probe.editor.srgbBitmap[x, y]
    worst = max(worst, abs(a.r - b.r), abs(a.g - b.g), abs(a.b - b.b), abs(a.a - b.a))
} }
print("toggle round trip, worst channel difference:", worst)

// Cost of the screen path: encode + makeCGImage.
for (w, h) in [(800, 600), (4032, 3024)] {
    let bitmap = Bitmap(width: w, height: h, fill: RGBA(r: 0.3, g: 0.5, b: 0.7) * 0.8)
    var best = Double.infinity
    for _ in 0..<3 {
        let start = Date()
        _ = bitmap.srgbEncoded().makeCGImage()
        best = min(best, Date().timeIntervalSince(start))
    }
    print("screen path \(w)×\(h): \(String(format: "%.1f", best * 1000)) ms")
}
