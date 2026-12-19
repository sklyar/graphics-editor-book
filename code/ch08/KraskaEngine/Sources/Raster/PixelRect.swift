//> pixel-rect
/// Прямоугольник из целых пикселей: столбцы x..<x+width, строки y..<y+height.
public struct PixelRect: Equatable, Sendable {
    public var x: Int
    public var y: Int
    public var width: Int
    public var height: Int

    public init(x: Int, y: Int, width: Int, height: Int) {
        precondition(width > 0 && height > 0, "прямоугольник не может быть пустым")
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    /// Номера столбцов и строк — удобно для `for x in rect.columns`.
    public var columns: Range<Int> { x..<(x + width) }
    public var rows: Range<Int> { y..<(y + height) }

    /// Наименьший прямоугольник, в котором помещаются оба.
    public func union(_ other: PixelRect) -> PixelRect {
        let left = min(x, other.x)
        let top = min(y, other.y)
        let right = max(x + width, other.x + other.width)
        let bottom = max(y + height, other.y + other.height)
        return PixelRect(x: left, y: top, width: right - left, height: bottom - top)
    }
}
//< pixel-rect
