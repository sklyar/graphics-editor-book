import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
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

//> png-alpha-test
@Test func pngKeepsAlpha() throws {
    // Прозрачный, непрозрачный и полупрозрачный пиксели. Альфа переживает файл точно, а цвет
    // полупрозрачного пикселя — с точностью до 1/255: при чтении Core Graphics снова
    // предумножает его и округляет до байта.
    let alpha: Float = 128 / 255
    var bitmap = Bitmap(width: 3, height: 1, fill: .clear)
    bitmap[1, 0] = RGBA(r: 0.2, g: 0.4, b: 0.6)
    bitmap[2, 0] = RGBA(r: 0.2, g: 0.4, b: 0.6) * alpha
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("kraska-alpha.png")
    try bitmap.writePNG(to: url)
    let loaded = try Bitmap(contentsOf: url)
    #expect(loaded[0, 0] == .clear)
    #expect(loaded[2, 0].a == alpha)
    let step: Float = 1 / 255
    let original = [bitmap[1, 0], bitmap[2, 0]]
    let read = [loaded[1, 0], loaded[2, 0]]
    for (o, l) in zip(original, read) {
        #expect(abs(o.r - l.r) <= step && abs(o.g - l.g) <= step && abs(o.b - l.b) <= step)
    }
}
//< png-alpha-test

@Test func missingFileThrows() {
    let url = URL(fileURLWithPath: "/nonexistent/kraska.png")
    #expect(throws: ImageFileError.cannotRead(url)) {
        try Bitmap(contentsOf: url)
    }
}

@Test func lineFanMatchesGolden() throws {
    // Веер отрезков из левого верхнего угла к правому и нижнему краю. Картинка нарочно
    // несимметрична и не квадратная: переворот или перестановку x и y эталон не простит.
    var bitmap = Bitmap(width: 33, height: 21)
    for t in stride(from: 0, through: 20, by: 4) {
        bitmap.drawLine(x0: 0, y0: 0, x1: 32, y1: t, color: .black)
    }
    for t in stride(from: 0, through: 32, by: 4) {
        bitmap.drawLine(x0: 0, y0: 0, x1: t, y1: 20, color: .black)
    }
    try expectMatchesGolden(bitmap, "line-fan")
}

@Test func exifOrientationIsApplied() throws {
    // 4 × 2 пикселя, чёрный пиксель в левом верхнем углу. Пишем JPEG с меткой
    // «повернуть на 90° по часовой стрелке» (EXIF 6), как это делает камера телефона.
    var bitmap = Bitmap(width: 4, height: 2)
    bitmap[0, 0] = .black
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("kraska-exif.jpg")
    let destination = try #require(CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil))
    let image = try #require(bitmap.makeCGImage())
    CGImageDestinationAddImage(destination, image, [kCGImagePropertyOrientation: 6] as CFDictionary)
    #expect(CGImageDestinationFinalize(destination))

    let loaded = try Bitmap(contentsOf: url)
    // После поворота картинка стоит вертикально, а левый верхний угол переехал в правый верхний.
    #expect(loaded.width == 2 && loaded.height == 4)
    #expect(loaded[1, 0].r < 0.2)
    #expect(loaded[0, 3].r > 0.8)
}
