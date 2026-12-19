import AppKit

// Measures the cost of one canvas update for the 800×600 document: Bitmap -> bytes -> CGImage.
// The harness builds app files in Debug, but rgba8() lives in the optimized engine.
let editor = Editor(width: 800, height: 600)
let clock = ContinuousClock()
var images: [CGImage] = []
let n = 200
var best = Duration.seconds(10)
for _ in 0..<5 {
    images.removeAll()
    let elapsed = clock.measure {
        for i in 0..<n {
            editor.beginStroke(x: i, y: i % 600)
            images.append(editor.bitmap.makeCGImage()!)
        }
    }
    best = min(best, elapsed / n)
}
print("per update (best of 5):", best)
