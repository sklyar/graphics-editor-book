//> point
/// Точка на плоскости с дробными координатами.
public struct Point: Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}
//< point

//> viewport-struct
/// Как документ расположен в виде. Точка документа d попадает в точку вида
/// v = d · scale + offset (отдельно по x и по y).
public struct Viewport: Equatable, Sendable {
    /// Сколько точек вида приходится на один пиксель документа.
    /// Меняется только через zoom(to:around:), чтобы не обойти проверку scale > 0.
    public private(set) var scale: Double
    /// Где в виде оказывается левый верхний угол документа.
    public var offset: Point

    public init(scale: Double = 1, offset: Point = Point(x: 0, y: 0)) {
        precondition(scale > 0, "масштаб должен быть положительным")
        self.scale = scale
        self.offset = offset
    }

    /// Из координат документа в координаты вида.
    public func toView(_ p: Point) -> Point {
        Point(x: p.x * scale + offset.x, y: p.y * scale + offset.y)
    }

    /// Из координат вида в координаты документа — обратное отображение.
    public func toDocument(_ p: Point) -> Point {
        Point(x: (p.x - offset.x) / scale, y: (p.y - offset.y) / scale)
    }
//< viewport-struct

//> viewport-zoom
    /// Меняет масштаб так, что точка документа под `anchor` (координаты вида) остаётся на месте.
    public mutating func zoom(to newScale: Double, around anchor: Point) {
        precondition(newScale > 0, "масштаб должен быть положительным")
        let fixed = toDocument(anchor)
        scale = newScale
        offset = Point(x: anchor.x - fixed.x * newScale, y: anchor.y - fixed.y * newScale)
    }

    /// Сдвигает документ в виде.
    public mutating func pan(dx: Double, dy: Double) {
        offset.x += dx
        offset.y += dy
    }

    /// Округляет смещение до кратного `step`. С шагом в один пиксель экрана
    /// границы пикселей документа попадают на границы пикселей экрана.
    public mutating func alignOffset(step: Double) {
        offset.x = (offset.x / step).rounded() * step
        offset.y = (offset.y / step).rounded() * step
    }
//< viewport-zoom

//> viewport-fit
    /// Масштаб и смещение, при которых документ целиком виден в центре вида.
    public static func fitting(
        documentWidth: Int, documentHeight: Int,
        viewWidth: Double, viewHeight: Double,
        margin: Double = 20
    ) -> Viewport {
        let availableWidth = max(viewWidth - 2 * margin, 1)
        let availableHeight = max(viewHeight - 2 * margin, 1)
        let scale = min(availableWidth / Double(documentWidth), availableHeight / Double(documentHeight))
        let offset = Point(
            x: (viewWidth - Double(documentWidth) * scale) / 2,
            y: (viewHeight - Double(documentHeight) * scale) / 2
        )
        return Viewport(scale: scale, offset: offset)
    }
}
//< viewport-fit
