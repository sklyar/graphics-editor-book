//> dab-spacing
/// Расставляет отпечатки вдоль пути мыши через равные промежутки.
/// Остаток пути переносится от события к событию, поэтому отпечатки ложатся
/// одинаково, на какие бы куски мышь ни разбила путь.
public struct DabSpacing: Sendable {
    /// Расстояние между соседними отпечатками, в пикселях документа.
    public let step: Double
    /// Где закончился путь в прошлый раз.
    private var last: Point
    /// Сколько ещё пройти от `last` до следующего отпечатка.
    private var untilNext: Double

    /// Путь начинается в точке `start`. Отпечаток в ней ставит тот, кто начал мазок.
    public init(start: Point, step: Double) {
        precondition(step > 0, "шаг должен быть положительным")
        self.step = step
        self.last = start
        self.untilNext = step
    }

    /// Продолжает путь до точки `point` и возвращает центры отпечатков на этом отрезке.
    public mutating func advance(to point: Point) -> [Point] {
        let dx = point.x - last.x
        let dy = point.y - last.y
        let length = (dx * dx + dy * dy).squareRoot()
        var centers: [Point] = []
        var distance = untilNext
        while distance <= length {
            let t = distance / length
            centers.append(Point(x: last.x + dx * t, y: last.y + dy * t))
            distance += step
        }
        untilNext = distance - length
        last = point
        return centers
    }
}
//< dab-spacing
