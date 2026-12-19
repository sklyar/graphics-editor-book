import AppKit
import Metal
import QuartzCore

// Figures for chapter 7. Brush strokes rendered with CARenderer (see ch06-alpha.swift).
// Usage: tools/harness/run.sh ch07 tools/harness/ch07-brush.swift <out dir>
// Writes strokes.png (fast and slow drags, hard and soft brush) and dab.png (one dab, zoomed).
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

// Strokes: each row is one drag from left to right; one dab per mouse event.
let strokes = Canvas(document: (240, 120), view: CGSize(width: 480, height: 260))
// The fitted viewport: 240 × 120 pixels into 480 × 260 points with 20-point margins.
let scale = min(440.0 / 240, 220.0 / 120)
func view(_ x: Double, _ y: Double) -> (Double, Double) {
    ((480 - 240 * scale) / 2 + x * scale, (260 - 120 * scale) / 2 + y * scale)
}
func drag(y: Double, step: Double) -> [(Double, Double)] {
    stride(from: 20.0, through: 220, by: step).map { view($0, y + sin($0 / 25) * 6) }
}
strokes.editor.brushSize = 16
strokes.editor.hardness = 1
strokes.stroke(drag(y: 20, step: 22))      // fast: dabs farther apart than the diameter
strokes.stroke(drag(y: 46, step: 2))       // slow: dabs overlap
strokes.editor.hardness = 0.2
strokes.stroke(drag(y: 72, step: 2))       // soft, slow
strokes.stroke(drag(y: 98, step: 3), opacity: 0.3)  // translucent: overlaps build up
strokes.render(to: "strokes.png")

// One hard dab, 7 pixels across, centered off the pixel grid, at high zoom with the pixel grid.
let close = Canvas(document: (14, 10), view: CGSize(width: 420, height: 300))
let fit = min(380.0 / 14, 260.0 / 10)
close.editor.brushSize = 7
close.editor.hardness = 1
close.stroke([((420 - 14 * fit) / 2 + 6.8 * fit, (300 - 10 * fit) / 2 + 5.3 * fit)])
close.render(to: "dab.png")
