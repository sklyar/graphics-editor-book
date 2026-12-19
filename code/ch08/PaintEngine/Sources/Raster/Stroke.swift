//> stroke-kinds
/// Чем мазок кладёт краску: кончиком карандаша или отпечатками кисти.
public enum StrokeTip: Sendable {
    case pencil
    case brush(Brush)
}

/// Что мазок делает с пикселями: красит цветом или стирает.
public enum StrokePaint: Sendable {
    case color(RGBA)
    case erase
}
//< stroke-kinds

//> stroke
/// Мазок — от нажатия кнопки до отпускания. Краска копится в маске, а на изображение
/// кладётся всегда поверх состояния до мазка. Поэтому внутри одного мазка краска
/// не накапливается: сколько бы раз мазок ни прошёл по пикселю, тот получит
/// не больше `opacity`.
public struct Stroke: Sendable {
    public let tip: StrokeTip
    public let paint: StrokePaint
    /// Непрозрачность всего мазка.
    public let opacity: Float
    /// Поток: какую долю пути к покрытию пиксель проходит за один проход кисти.
    public let flow: Float
    /// Поток одного отпечатка: пиксель в середине мазка накрывают 16 отпечатков подряд,
    /// и вместе они дают примерно `flow`.
    private let dabFlow: Float
    /// Изображение до мазка. Оно же — запись для отмены.
    public let before: Bitmap
    /// Буфер мазка: сколько краски мазок положил в каждый пиксель.
    private var mask: Mask
    /// Расстановка отпечатков; у карандаша её нет.
    private var spacing: DabSpacing?
    /// Последняя точка пути.
    private var last: Point
    /// Пиксели, которые мазок уже затронул. nil — пока ни одного.
    public private(set) var bounds: PixelRect?
//< stroke

//> stroke-init
    /// Начинает мазок в точке `start` и сразу кладёт первую краску на `bitmap`.
    public init(
        tip: StrokeTip, paint: StrokePaint, opacity: Float, flow: Float = 1,
        start: Point, on bitmap: inout Bitmap
    ) {
        precondition((0...1).contains(opacity), "непрозрачность — от 0 до 1")
        precondition((0...1).contains(flow), "поток — от 0 до 1")
        self.tip = tip
        self.paint = paint
        self.opacity = opacity
        self.flow = flow
        // 1 − (1 − dabFlow)^16 = flow, то есть 1 − dabFlow — корень 16-й степени из 1 − flow.
        // Корень 16-й степени — это четыре квадратных корня подряд.
        var keep = 1 - flow
        for _ in 0..<4 {
            keep = keep.squareRoot()
        }
        self.dabFlow = 1 - keep
        self.before = bitmap
        self.mask = Mask(width: bitmap.width, height: bitmap.height)
        self.last = start
        switch tip {
        case .pencil:
            spacing = nil
            addLine(from: start, to: start, on: &bitmap)
        case .brush(let brush):
            // Шаг — шестнадцатая часть диаметра, у любой кисти: тогда пиксель в середине
            // мазка всегда накрывают 16 отпечатков, и поток отпечатка посчитан верно.
            spacing = DabSpacing(start: start, step: Double(brush.diameter) / 16)
            addDab(brush, at: start, on: &bitmap)
        }
    }
//< stroke-init

//> stroke-move
    /// Продолжает мазок до точки `point`.
    public mutating func move(to point: Point, on bitmap: inout Bitmap) {
        switch tip {
        case .pencil:
            addLine(from: last, to: point, on: &bitmap)
        case .brush(let brush):
            // У кисти расстановка есть всегда: её создал init.
            for center in spacing!.advance(to: point) {
                addDab(brush, at: center, on: &bitmap)
            }
        }
        last = point
    }
//< stroke-move

//> stroke-add
    /// Отпечаток кисти: в маску, а изменившийся квадрат — на изображение.
    private mutating func addDab(_ brush: Brush, at center: Point, on bitmap: inout Bitmap) {
        guard let rect = mask.stamp(brush, at: center, flow: dabFlow) else { return }
        composite(rect, on: &bitmap)
    }

    /// Отрезок карандаша: пиксели отрезка в маске становятся 1.
    /// Повторный проход по пикселю ничего не меняет — 1 уже там.
    private mutating func addLine(from start: Point, to end: Point, on bitmap: inout Bitmap) {
        let x0 = Int(start.x.rounded(.down)), y0 = Int(start.y.rounded(.down))
        let x1 = Int(end.x.rounded(.down)), y1 = Int(end.y.rounded(.down))
        var touched: PixelRect?
        forEachLinePixel(x0: x0, y0: y0, x1: x1, y1: y1) { x, y in
            guard mask.contains(x: x, y: y) else { return }
            mask[x, y] = 1
            let pixel = PixelRect(x: x, y: y, width: 1, height: 1)
            touched = touched.map { $0.union(pixel) } ?? pixel
        }
        if let touched {
            composite(touched, on: &bitmap)
        }
    }
//< stroke-add

//> stroke-composite
    /// Пересчитывает пиксели `rect`: состояние до мазка плюс краска из маски.
    private mutating func composite(_ rect: PixelRect, on bitmap: inout Bitmap) {
        bounds = bounds.map { $0.union(rect) } ?? rect
        for y in rect.rows {
            for x in rect.columns {
                let k = mask[x, y] * opacity
                let below = before[x, y]
                switch paint {
                case .color(let color):
                    bitmap[x, y] = (color * k).over(below)
                case .erase:
                    // Destination-out: от пикселя остаётся доля (1 − k), всех четырёх каналов.
                    bitmap[x, y] = below * (1 - k)
                }
            }
        }
    }
}
//< stroke-composite
