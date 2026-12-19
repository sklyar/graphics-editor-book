//> rgba
/// Цвет одного пикселя. Каждый канал — число от 0 до 1.
/// Альфа `a` — непрозрачность: 0 — пикселя не видно, 1 — он закрывает всё под собой.
/// Цвет хранится с предумноженной альфой: r, g и b уже умножены на a.
public struct RGBA: Equatable, Sendable {
//< rgba
    public var r: Float
    public var g: Float
    public var b: Float
    public var a: Float

    public init(r: Float, g: Float, b: Float, a: Float = 1) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public static let black = RGBA(r: 0, g: 0, b: 0)
    public static let white = RGBA(r: 1, g: 1, b: 1)
//> rgba-clear
    /// Полностью прозрачный пиксель. С предумноженной альфой у него нет цвета: все нули.
    public static let clear = RGBA(r: 0, g: 0, b: 0, a: 0)
//< rgba-clear
}
