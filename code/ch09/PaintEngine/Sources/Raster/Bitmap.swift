/// Растровое изображение: прямоугольная сетка пикселей.
/// Пиксели хранятся построчно: сначала вся строка y = 0, потом y = 1 и так далее.
public struct Bitmap: Equatable, Sendable {
    public let width: Int
    public let height: Int
    private(set) var pixels: [RGBA]

    public init(width: Int, height: Int, fill: RGBA = .white) {
        precondition(width > 0 && height > 0, "размер должен быть положительным")
        self.width = width
        self.height = height
        self.pixels = Array(repeating: fill, count: width * height)
    }

    /// Лежит ли пиксель (x, y) внутри изображения.
    public func contains(x: Int, y: Int) -> Bool {
        x >= 0 && x < width && y >= 0 && y < height
    }

    /// Доступ к пикселю по координатам: `bitmap[x, y]`.
    public subscript(x: Int, y: Int) -> RGBA {
        get {
            precondition(contains(x: x, y: y), "пиксель (\(x), \(y)) вне изображения")
            return pixels[y * width + x]
        }
        set {
            precondition(contains(x: x, y: y), "пиксель (\(x), \(y)) вне изображения")
            pixels[y * width + x] = newValue
        }
    }
}

extension Bitmap {
    /// Красит пиксель, если он внутри изображения. Точки снаружи молча пропускает.
    public mutating func plot(x: Int, y: Int, color: RGBA) {
        guard contains(x: x, y: y) else { return }
        self[x, y] = color
    }

    /// Кладёт цвет поверх пикселя («over»). Точки снаружи молча пропускает.
    public mutating func blend(x: Int, y: Int, color: RGBA) {
        guard contains(x: x, y: y) else { return }
        self[x, y] = color.over(self[x, y])
    }
}

//> map-pixels
extension Bitmap {
    /// Новая картинка того же размера: каждый пиксель пропущен через `transform`.
    public func mapPixels(_ transform: (RGBA) -> RGBA) -> Bitmap {
        var result = self
        result.pixels = pixels.map(transform)
        return result
    }
}
//< map-pixels
