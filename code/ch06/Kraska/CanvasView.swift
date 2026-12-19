import AppKit
import SwiftUI
import Raster
import RasterPlatform

/// Холст: показывает документ в нужном масштабе и принимает события мыши и трекпада.
final class CanvasNSView: NSView {
    let editor: Editor

    /// Как документ расположен в виде. Хранит точные дробные значения; на экран идёт
    /// выровненная копия `shownViewport`, иначе мелкие сдвиги терялись бы при округлении.
    private var viewport = Viewport()
    /// Версия изображения, которую сейчас показывает imageLayer.
    private var shownRevision = -1
    /// Документ нужно вписать в вид: при первом показе и когда открыт файл другого размера.
    private var needsFit = true
    /// Размер документа, который мы показывали в прошлый раз.
    private var shownSize = (width: 0, height: 0)

    /// Слой с картинкой документа и слой с сеткой пикселей поверх неё.
    private let imageLayer = CALayer()
    private let gridLayer = CAShapeLayer()
//> canvas-checker-layer
    /// Шахматка под картинкой: сквозь прозрачные пиксели видна она. В документе её нет.
    private let checkerLayer = CALayer()
//< canvas-checker-layer

    /// Пределы увеличения: сколько пикселей экрана приходится на один пиксель документа.
    private let minZoom = 1.0 / 8
    private let maxZoom = 64.0
    /// С какого увеличения показывать сетку пикселей.
    private let gridZoom = 8.0

    init(editor: Editor) {
        self.editor = editor
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = CGColor(gray: 0.32, alpha: 1)
        imageLayer.magnificationFilter = .nearest
        imageLayer.minificationFilter = .trilinear
        gridLayer.fillColor = nil
        gridLayer.strokeColor = CGColor(gray: 0.5, alpha: 0.5)
//> canvas-checker-add
        checkerLayer.backgroundColor = Self.checkerboard(cell: 8)
        layer?.addSublayer(checkerLayer)
//< canvas-checker-add
        layer?.addSublayer(imageLayer)
        layer?.addSublayer(gridLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) не поддерживается")
    }

//> canvas-checkerboard
    /// Узор шахматки: белые и светло-серые клетки со стороной `cell` точек.
    /// Цвет-узор (pattern) слой повторяет сам, сколько бы места ни занимал.
    private static func checkerboard(cell: Double) -> CGColor {
        let size = NSSize(width: 2 * cell, height: 2 * cell)
        let tile = NSImage(size: size, flipped: false) { rect in
            NSColor.white.setFill()
            rect.fill()
            NSColor(white: 0.8, alpha: 1).setFill()
            NSRect(x: 0, y: 0, width: cell, height: cell).fill()
            NSRect(x: cell, y: cell, width: cell, height: cell).fill()
            return true
        }
        return NSColor(patternImage: tile).cgColor
    }
//< canvas-checkerboard

    // Ось y направлена вниз, как строки нашего изображения.
    override var isFlipped: Bool { true }

    // Мы сами задаём содержимое слоёв, а не рисуем через draw(_:).
    override var wantsUpdateLayer: Bool { true }

    /// Сколько пикселей экрана в одной точке: 2 на Retina, 1 на обычном мониторе.
    private var backingScale: Double {
        Double(window?.backingScaleFactor ?? 2)
    }

    /// Увеличение: сколько пикселей экрана приходится на пиксель документа. 1 — это «100%».
    private var zoom: Double {
        viewport.scale * backingScale
    }

    /// То, что видно на экране: смещение выровнено по пикселям экрана, чтобы границы
    /// пикселей документа попадали на границы пикселей экрана.
    private var shownViewport: Viewport {
        var shown = viewport
        shown.alignOffset(step: 1 / backingScale)
        return shown
    }

    /// Вписывает документ в вид целиком, не выходя за пределы увеличения.
    private func fitDocument() {
        viewport = Viewport.fitting(
            documentWidth: editor.bitmap.width, documentHeight: editor.bitmap.height,
            viewWidth: bounds.width, viewHeight: bounds.height
        )
        needsFit = false
        // Крошечная иконка вписалась бы с увеличением больше maxZoom, огромное фото — меньше minZoom.
        let center = Point(x: bounds.midX, y: bounds.midY)
        zoom(by: 1, around: center)
    }

    /// Меняет увеличение в `factor` раз, удерживая на месте точку вида `anchor`.
    private func zoom(by factor: Double, around anchor: Point) {
        let newZoom = min(max(zoom * factor, minZoom), maxZoom)
        viewport.zoom(to: newZoom / backingScale, around: anchor)
        needsDisplay = true
    }

    override func updateLayer() {
        let size = (width: editor.bitmap.width, height: editor.bitmap.height)
        if size != shownSize {
            shownSize = size
            needsFit = true
        }
        if needsFit && bounds.width > 0 && bounds.height > 0 {
            fitDocument()
        }
        // Без этого Core Animation плавно анимировал бы каждое изменение рамки слоя.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // Картинку пересобираем, только если изменились пиксели: при прокрутке и
        // масштабировании меняется лишь рамка слоя.
        if editor.revision != shownRevision {
            imageLayer.contents = editor.bitmap.makeCGImage()
            shownRevision = editor.revision
        }
        imageLayer.frame = documentRect()
//> canvas-checker-frame
        checkerLayer.frame = imageLayer.frame
//< canvas-checker-frame
        updateGrid()
        CATransaction.commit()
    }

    /// Прямоугольник документа в координатах вида.
    private func documentRect() -> CGRect {
        let shown = shownViewport
        let topLeft = shown.toView(Point(x: 0, y: 0))
        return CGRect(
            x: topLeft.x, y: topLeft.y,
            width: Double(editor.bitmap.width) * shown.scale,
            height: Double(editor.bitmap.height) * shown.scale
        )
    }

    /// Линии сетки по границам пикселей документа — только в видимой части.
    private func updateGrid() {
        let visible = documentRect().intersection(bounds)
        // Мелко или документ целиком за краем вида — сетка не нужна.
        guard zoom >= gridZoom, !visible.isEmpty else {
            gridLayer.path = nil
            return
        }
        let shown = shownViewport
        let topLeft = shown.toDocument(Point(x: visible.minX, y: visible.minY))
        let bottomRight = shown.toDocument(Point(x: visible.maxX, y: visible.maxY))
        let path = CGMutablePath()
        for x in stride(from: topLeft.x.rounded(.up), through: bottomRight.x, by: 1) {
            let viewX = shown.toView(Point(x: x, y: 0)).x
            path.move(to: CGPoint(x: viewX, y: visible.minY))
            path.addLine(to: CGPoint(x: viewX, y: visible.maxY))
        }
        for y in stride(from: topLeft.y.rounded(.up), through: bottomRight.y, by: 1) {
            let viewY = shown.toView(Point(x: 0, y: y)).y
            path.move(to: CGPoint(x: visible.minX, y: viewY))
            path.addLine(to: CGPoint(x: visible.maxX, y: viewY))
        }
        gridLayer.frame = bounds
        gridLayer.lineWidth = 1 / backingScale
        gridLayer.path = path
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsDisplay = true
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        let (x, y) = pixel(at: event)
        editor.beginStroke(x: x, y: y)
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        let (x, y) = pixel(at: event)
        editor.continueStroke(x: x, y: y)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        editor.endStroke()
    }

    /// Точка события в координатах вида.
    private func viewPoint(of event: NSEvent) -> Point {
        let point = convert(event.locationInWindow, from: nil)
        return Point(x: point.x, y: point.y)
    }

    /// Пиксель документа под курсором.
    private func pixel(at event: NSEvent) -> (x: Int, y: Int) {
        // Тот же вид, что на экране: пиксель под курсором — это пиксель, который видит человек.
        let p = shownViewport.toDocument(viewPoint(of: event))
        // Пиксель (x, y) занимает квадрат [x, x+1) × [y, y+1): округляем вниз.
        return (Int(p.x.rounded(.down)), Int(p.y.rounded(.down)))
    }

    /// Прокрутка двумя пальцами или колесом двигает документ, а с ⌘ — масштабирует.
    override func scrollWheel(with event: NSEvent) {
        // Трекпад сообщает сдвиг в точках, колесо мыши — в «строках».
        let lineHeight = event.hasPreciseScrollingDeltas ? 1.0 : 10.0
        let dx = event.scrollingDeltaX * lineHeight
        let dy = event.scrollingDeltaY * lineHeight
        if event.modifierFlags.contains(.command) {
            zoom(by: pow(1.01, dy), around: viewPoint(of: event))
        } else {
            viewport.pan(dx: dx, dy: dy)
            needsDisplay = true
        }
    }

    /// Щипок на трекпаде.
    override func magnify(with event: NSEvent) {
        zoom(by: 1 + event.magnification, around: viewPoint(of: event))
    }

    /// Двойное касание двумя пальцами: «вписать в окно» ↔ «100%».
    override func smartMagnify(with event: NSEvent) {
        if abs(zoom - 1) < 0.001 {
            fitDocument()
            needsDisplay = true
        } else {
            zoom(by: 1 / zoom, around: viewPoint(of: event))
        }
    }
}

/// Обёртка, которая позволяет вставить наш NSView в интерфейс SwiftUI.
struct CanvasView: NSViewRepresentable {
    let editor: Editor

    func makeNSView(context: Context) -> CanvasNSView {
        CanvasNSView(editor: editor)
    }

    func updateNSView(_ nsView: CanvasNSView, context: Context) {}
}
