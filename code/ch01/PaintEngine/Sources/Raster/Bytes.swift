//> quantize
/// Переводит значение канала из диапазона 0...1 в целое 0...255.
func quantize(_ value: Float) -> UInt8 {
    // Сравнение `value > 0` ложно и для NaN, поэтому NaN тоже станет нулём.
    let clamped = value > 0 ? min(value, 1) : 0
    return UInt8((clamped * 255).rounded())
}
//< quantize

//> rgba8
extension Bitmap {
    /// Пиксели в виде байтов: R, G, B, A по одному байту на канал, строка за строкой.
    public func rgba8() -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        for (i, color) in pixels.enumerated() {
            bytes[i * 4 + 0] = quantize(color.r)
            bytes[i * 4 + 1] = quantize(color.g)
            bytes[i * 4 + 2] = quantize(color.b)
            bytes[i * 4 + 3] = quantize(color.a)
        }
        return bytes
    }
}
//< rgba8
