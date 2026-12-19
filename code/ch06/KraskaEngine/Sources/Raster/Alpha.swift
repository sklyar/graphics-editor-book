//> rgba-operators
extension RGBA {
    /// Сумма двух цветов: поканально.
    public static func + (lhs: RGBA, rhs: RGBA) -> RGBA {
        RGBA(r: lhs.r + rhs.r, g: lhs.g + rhs.g, b: lhs.b + rhs.b, a: lhs.a + rhs.a)
    }

    /// Цвет, умноженный на число: все четыре канала, включая альфу.
    /// Для предумноженного цвета это и есть «сделать его в k раз прозрачнее».
    public static func * (color: RGBA, k: Float) -> RGBA {
        RGBA(r: color.r * k, g: color.g * k, b: color.b * k, a: color.a * k)
    }
}
//< rgba-operators

//> rgba-over
extension RGBA {
    /// Портер–Дафф «over»: этот цвет поверх `below`.
    /// Сквозь пиксель с альфой a видна доля (1 − a) того, что под ним.
    public func over(_ below: RGBA) -> RGBA {
        self + below * (1 - a)
    }
}
//< rgba-over

//> rgba-unpremultiplied
extension RGBA {
    /// Цвет с «прямой» альфой: r, g, b делим обратно на a.
    /// У полностью прозрачного пикселя цвета нет — возвращаем прозрачный.
    /// Результат — уже не предумноженный цвет: класть его в Bitmap нельзя.
    public func unpremultiplied() -> RGBA {
        guard a > 0 else { return .clear }
        return RGBA(r: r / a, g: g / a, b: b / a, a: a)
    }
}
//< rgba-unpremultiplied
