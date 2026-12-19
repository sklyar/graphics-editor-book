import AppKit

// Measures the cost of one canvas update: Bitmap -> bytes -> CGImage for 512×384.
let editor = Editor(width: 512, height: 384)
let clock = ContinuousClock()
var images: [CGImage] = []
let n = 200
let elapsed = clock.measure {
    for i in 0..<n {
        editor.plot(x: i, y: i % 384)
        images.append(editor.bitmap.makeCGImage()!)
    }
}
print("per update:", elapsed / n)
