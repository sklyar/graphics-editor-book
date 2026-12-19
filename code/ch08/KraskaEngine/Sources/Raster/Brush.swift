/// Круглая кисть: какого размера отпечаток и насколько мягкий у него край.
public struct Brush: Equatable, Sendable {
    /// Диаметр отпечатка в пикселях документа.
    public let diameter: Float
    /// Жёсткость: 1 — край резкий (но сглаженный), 0 — краска спадает от самого центра.
    public let hardness: Float

    public init(diameter: Float, hardness: Float = 1) {
        precondition(diameter > 0, "диаметр должен быть положительным")
        precondition((0...1).contains(hardness), "жёсткость — от 0 до 1")
        self.diameter = diameter
        self.hardness = hardness
    }

    public var radius: Float { diameter / 2 }
}

extension Brush {
    /// Сколько краски получает пиксель, центр которого на расстоянии `distance`
    /// от центра отпечатка: от 0 до 1.
    public func coverage(atDistance distance: Float) -> Float {
        // Знаковое расстояние до края круга: внутри отрицательное, снаружи положительное.
        let signed = distance - radius
        // Сглаженный край: пока край проходит через пиксель шириной 1,
        // покрытие падает от 1 до 0.
        let edge = min(max(0.5 - signed, 0), 1)
        guard hardness < 1 else { return edge }
        // Внутри круга радиусом radius · hardness краска полная. Мягкий спад кончается там же,
        // где сглаженный край, — в полупикселе за краем, и он не уже одного пикселя:
        // иначе почти жёсткая кисть потеряла бы сглаживание.
        let inner = min(radius * hardness, radius - 0.5)
        let outer = radius + 0.5
        guard distance > inner else { return 1 }
        // t = 1 на внутреннем круге, 0 — в полупикселе за краем.
        let t = max((outer - distance) / (outer - inner), 0)
        let soft = t * t * (3 - 2 * t)
        return min(edge, soft)
    }
}

//> brush-bounds
extension Brush {
    /// Пиксели изображения width × height, которых может коснуться отпечаток
    /// с центром `center`. nil — отпечаток целиком за краем.
    public func bounds(at center: Point, width: Int, height: Int) -> PixelRect? {
        // Отпечаток может задеть только пиксели в квадрате вокруг круга;
        // запас в один пиксель — на сглаженный край.
        let reach = Double(radius) + 1
        // Ограничиваем квадрат краями изображения ещё в Double: центр может быть
        // сколь угодно далеко, а Int(...) от огромного числа остановил бы программу.
        let left = max((center.x - reach).rounded(.down), 0)
        let right = min((center.x + reach).rounded(.up), Double(width - 1))
        let top = max((center.y - reach).rounded(.down), 0)
        let bottom = min((center.y + reach).rounded(.up), Double(height - 1))
        guard left <= right, top <= bottom else { return nil }
        return PixelRect(
            x: Int(left), y: Int(top),
            width: Int(right - left) + 1, height: Int(bottom - top) + 1
        )
    }

    /// Сколько краски получает пиксель (x, y) от отпечатка с центром `center`.
    public func coverage(ofPixelX x: Int, y: Int, center: Point) -> Float {
        // Центр пикселя (x, y) — точка (x + 0.5, y + 0.5).
        let dx = Float(Double(x) + 0.5 - center.x)
        let dy = Float(Double(y) + 0.5 - center.y)
        return coverage(atDistance: (dx * dx + dy * dy).squareRoot())
    }
}
//< brush-bounds

//> stamp
extension Bitmap {
    /// Кладёт отпечаток кисти с центром в точке `center` поверх изображения.
    /// Координаты центра — дробные, в пикселях документа.
    public mutating func stamp(_ brush: Brush, at center: Point, color: RGBA) {
        guard let rect = brush.bounds(at: center, width: width, height: height) else { return }
        for y in rect.rows {
            for x in rect.columns {
                let k = brush.coverage(ofPixelX: x, y: y, center: center)
                if k > 0 {
                    self[x, y] = (color * k).over(self[x, y])
                }
            }
        }
    }
}
//< stamp
