import Foundation
import Observation
import Raster
import RasterPlatform

/// Состояние редактора: изображение, его файл и текущий мазок.
/// @Observable: SwiftUI и наш холст сами узнают, когда меняется изображение.
@Observable
final class Editor {
    /// Изображение. Любое его изменение увеличивает `revision`.
    var bitmap: Bitmap {
        didSet { revision += 1 }
    }

    /// Номер версии изображения: по нему холст понимает, что картинку пора пересобрать.
    private(set) var revision = 0

    /// Файл, в который мы уже сохраняли это изображение. Открытый файл сюда не попадает:
    /// «Сохранить» не должна молча перезаписать оригинал (наш PNG теряет 16 бит и P3).
    private(set) var fileURL: URL?

    /// Имя, которое предложить при первом сохранении.
    private(set) var suggestedName = "Без названия"

//> editor-last-point
    /// Последняя точка мазка в координатах документа. nil — кнопка мыши не нажата.
    /// Интерфейсу она не нужна, поэтому за ней не следим.
    @ObservationIgnored private var lastPoint: Point?
//< editor-last-point

//> editor-tool
    /// Чем рисуем.
    var tool = Tool.brush

    /// Размер кисти в пикселях документа и жёсткость её края.
    var brushSize: Float = 20
    var hardness: Float = 0.8

    private var brush: Brush {
        Brush(diameter: brushSize, hardness: hardness)
    }

    /// Цвет краски и её непрозрачность (ползунок на панели настроек).
//< editor-tool
    var color = RGBA.black
    var opacity: Float = 1

//> editor-paint-comment
    /// Чем красят инструменты. Цвет предумножен на альфу, поэтому
//< editor-paint-comment
    /// непрозрачность умножает все четыре канала.
    private var paint: RGBA {
        color * opacity
    }

    init(width: Int, height: Int) {
        bitmap = Bitmap(width: width, height: height, fill: .clear)
    }

//> editor-stroke
    /// Кнопка нажата: карандаш ставит первую точку, кисть — первый отпечаток.
    func beginStroke(at point: Point) {
        switch tool {
        case .pencil:
            let p = Self.pixel(containing: point)
            bitmap.blend(x: p.x, y: p.y, color: paint)
        case .brush:
            bitmap.stamp(brush, at: point, color: paint)
        }
        lastPoint = point
    }

    /// Мышь сдвинулась: карандаш соединяет отрезком предыдущую точку с новой,
    /// кисть ставит отпечаток в новой точке.
    func continueStroke(to point: Point) {
        guard let last = lastPoint else { return }
        switch tool {
        case .pencil:
            let from = Self.pixel(containing: last)
            let to = Self.pixel(containing: point)
            bitmap.drawLine(x0: from.x, y0: from.y, x1: to.x, y1: to.y, color: paint)
        case .brush:
            // Пока один отпечаток на событие мыши. Промежутки заполним в главе 8.
            bitmap.stamp(brush, at: point, color: paint)
        }
        lastPoint = point
    }

    /// Пиксель, в квадрат которого попадает точка: [x, x+1) × [y, y+1).
    private static func pixel(containing point: Point) -> (x: Int, y: Int) {
        (Int(point.x.rounded(.down)), Int(point.y.rounded(.down)))
    }

//< editor-stroke
    /// Кнопка отпущена: мазок закончен.
    func endStroke() {
        lastPoint = nil
    }

    /// Открывает изображение из файла вместо текущего.
    func open(_ url: URL) throws {
        bitmap = try Bitmap(contentsOf: url)
        fileURL = nil
        suggestedName = url.deletingPathExtension().lastPathComponent
    }

    /// Сохраняет изображение в PNG.
    func save(to url: URL) throws {
        try bitmap.writePNG(to: url)
        fileURL = url
        suggestedName = url.deletingPathExtension().lastPathComponent
    }
}
