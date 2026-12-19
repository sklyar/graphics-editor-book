import AppKit
import Metal
import QuartzCore

// Figures for chapter 6. Draws translucent pencil strokes on the transparent document and renders
// the canvas with CARenderer into a Metal texture: the real Core Animation renderer, so the
// checkerboard pattern layer and the nearest-neighbor magnification look as on screen.
// Usage: tools/harness/run.sh ch06 tools/harness/ch06-alpha.swift <out dir>
// Writes canvas.png (overview) and joints.png (close-up of the darker joints).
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

    func stroke(_ points: [(Double, Double)], opacity: Float) {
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

// Overview: an opaque line and two translucent zigzags that cross it and each other.
let overview = Canvas(document: (120, 80), view: CGSize(width: 420, height: 300))
func zigzag(top: Double, bottom: Double) -> [(Double, Double)] {
    stride(from: 60.0, through: 360, by: 25).enumerated().map { ($0.1, $0.0 % 2 == 0 ? top : bottom) }
}
overview.stroke([(60, 60), (360, 60)], opacity: 1)
overview.stroke(zigzag(top: 40, bottom: 160), opacity: 0.5)
overview.stroke(zigzag(top: 240, bottom: 100), opacity: 0.25)
overview.render(to: "canvas.png")

// Close-up: one stroke of three segments at 50%. The pixels where segments meet got the color twice.
let closeUp = Canvas(document: (24, 10), view: CGSize(width: 420, height: 200))
// The fitted viewport: 24 × 10 pixels into 420 × 200 points with 20-point margins.
let fit = min(380.0 / 24, 160.0 / 10)
func center(_ x: Double, _ y: Double) -> (Double, Double) {
    ((420 - 24 * fit) / 2 + (x + 0.5) * fit, (200 - 10 * fit) / 2 + (y + 0.5) * fit)
}
closeUp.stroke([center(1, 8), center(8, 1), center(15, 8), center(22, 1)], opacity: 0.5)
let joints = [(8, 1), (15, 8)].map { closeUp.editor.bitmap[$0.0, $0.1].a }
print("alpha in the middle of a segment:", closeUp.editor.bitmap[4, 5].a, "at the joints:", joints)
closeUp.render(to: "joints.png")
