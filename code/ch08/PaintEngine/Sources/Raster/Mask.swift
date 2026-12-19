//> mask
/// Одноканальное изображение: по одному числу от 0 до 1 на пиксель.
/// Буфер мазка хранит в нём, сколько краски мазок уже положил в каждый пиксель.
public struct Mask: Equatable, Sendable {
    public let width: Int
    public let height: Int
    private var values: [Float]

    public init(width: Int, height: Int) {
        precondition(width > 0 && height > 0, "размер должен быть положительным")
        self.width = width
        self.height = height
        self.values = Array(repeating: 0, count: width * height)
    }

    public func contains(x: Int, y: Int) -> Bool {
        x >= 0 && x < width && y >= 0 && y < height
    }

    public subscript(x: Int, y: Int) -> Float {
        get {
            precondition(contains(x: x, y: y), "пиксель (\(x), \(y)) вне маски")
            return values[y * width + x]
        }
        set {
            precondition(contains(x: x, y: y), "пиксель (\(x), \(y)) вне маски")
            values[y * width + x] = newValue
        }
    }
}
//< mask

//> mask-stamp
extension Mask {
    /// Добавляет в маску отпечаток кисти и возвращает прямоугольник пикселей, которые
    /// изменились. nil — не изменилось ничего.
    /// Значение пикселя растёт к покрытию отпечатка, но никогда его не превышает:
    /// с потоком 1 сразу становится им, с потоком 0.25 — проходит четверть пути.
    @discardableResult
    public mutating func stamp(_ brush: Brush, at center: Point, flow: Float) -> PixelRect? {
        guard let rect = brush.bounds(at: center, width: width, height: height) else { return nil }
        var changed: PixelRect?
        for y in rect.rows {
            for x in rect.columns {
                let k = brush.coverage(ofPixelX: x, y: y, center: center)
                let m = self[x, y]
                if k > m {
                    self[x, y] = m + (k - m) * flow
                    let pixel = PixelRect(x: x, y: y, width: 1, height: 1)
                    changed = changed.map { $0.union(pixel) } ?? pixel
                }
            }
        }
        return changed
    }
}
//< mask-stamp
