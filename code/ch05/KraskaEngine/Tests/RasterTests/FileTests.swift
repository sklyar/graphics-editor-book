//> file-tests
import Foundation
import Testing
import Raster
import RasterPlatform

@Test func pngRoundTrip() throws {
    // Цвета, кратные 1/255, переживают запись в 8 бит без потерь.
    var bitmap = Bitmap(width: 5, height: 3)
    for y in 0..<3 {
        for x in 0..<5 {
            bitmap[x, y] = RGBA(r: Float(x * 60) / 255, g: Float(y * 100) / 255, b: 17 / 255)
        }
    }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("kraska-roundtrip.png")
    try bitmap.writePNG(to: url)
    let loaded = try Bitmap(contentsOf: url)
    #expect(loaded == bitmap)
}

@Test func missingFileThrows() {
    let url = URL(fileURLWithPath: "/nonexistent/kraska.png")
    #expect(throws: ImageFileError.cannotRead(url)) {
        try Bitmap(contentsOf: url)
    }
}

@Test func lineFanMatchesGolden() throws {
    // Веер отрезков из центра во все стороны — сразу все октанты Брезенхема.
    var bitmap = Bitmap(width: 33, height: 33)
    for t in stride(from: 0, through: 32, by: 4) {
        for (x, y) in [(t, 0), (t, 32), (0, t), (32, t)] {
            bitmap.drawLine(x0: 16, y0: 16, x1: x, y1: y, color: .black)
        }
    }
    try expectMatchesGolden(bitmap, "line-fan")
}
//< file-tests
