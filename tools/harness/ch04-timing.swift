import AppKit

// Measures how long it takes to turn the whole document into a CGImage (Bitmap -> bytes ->
// CGImage) for the 800×600 document and for a 12-megapixel photo size (4032×3024).
// The harness builds app files in Debug, but rgba8() lives in the optimized engine.
let clock = ContinuousClock()
for (w, h, n) in [(800, 600, 100), (4032, 3024, 5)] {
    let editor = Editor(width: w, height: h)
    var best = Duration.seconds(100)
    for _ in 0..<5 {
        var images: [CGImage] = []
        let elapsed = clock.measure {
            for i in 0..<n {
                editor.beginStroke(x: i, y: i)
                images.append(editor.bitmap.makeCGImage()!)
            }
        }
        best = min(best, elapsed / n)
    }
    print("\(w)×\(h): per image (best of 5):", best, "revision:", editor.revision)
}
