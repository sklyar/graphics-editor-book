/// Переводит значение канала из диапазона 0...1 в целое 0...255.
func quantize(_ value: Float) -> UInt8 {
    // Сравнение `value > 0` ложно и для NaN, поэтому NaN тоже станет нулём.
    let clamped = value > 0 ? min(value, 1) : 0
    return UInt8((clamped * 255).rounded())
}

//> rgba8
extension Bitmap {
    /// Пиксели в виде байтов: R, G, B, A по одному байту на канал, строка за строкой.
    /// Цвет предумножен на альфу, как в памяти. С `straight: true` — «прямая» альфа,
    /// как её хранят файлы PNG.
    public func rgba8(straight: Bool = false) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        for (i, pixel) in pixels.enumerated() {
            let color = straight ? pixel.unpremultiplied() : pixel
            bytes[i * 4 + 0] = quantize(color.r)
            bytes[i * 4 + 1] = quantize(color.g)
            bytes[i * 4 + 2] = quantize(color.b)
            bytes[i * 4 + 3] = quantize(color.a)
        }
        return bytes
    }
}
//< rgba8

//> from-rgba8-doc
extension Bitmap {
    /// Обратное к rgba8(): собирает изображение из байтов R, G, B, A, строка за строкой.
    /// Цвет в байтах уже предумножен на альфу.
//< from-rgba8-doc
    public init(width: Int, height: Int, rgba8 bytes: [UInt8]) {
        precondition(bytes.count == width * height * 4, "нужно ровно 4 байта на пиксель")
        self.init(width: width, height: height)
        for y in 0..<height {
            for x in 0..<width {
                let i = (y * width + x) * 4
                self[x, y] = RGBA(
                    r: Float(bytes[i + 0]) / 255,
                    g: Float(bytes[i + 1]) / 255,
                    b: Float(bytes[i + 2]) / 255,
                    a: Float(bytes[i + 3]) / 255
                )
            }
        }
    }
}
