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

//> editor-file-url
    /// Файл, в который мы уже сохраняли это изображение. Открытый файл сюда не попадает:
    /// «Сохранить» не должна молча перезаписать оригинал (наш PNG теряет 16 бит и P3).
    private(set) var fileURL: URL?
//< editor-file-url

    /// Имя, которое предложить при первом сохранении.
    private(set) var suggestedName = "Без названия"

    /// Последняя точка мазка. nil — кнопка мыши не нажата.
    /// Интерфейсу она не нужна, поэтому за ней не следим.
    @ObservationIgnored private var lastPoint: (x: Int, y: Int)?

//> editor-paint
    /// Цвет карандаша и его непрозрачность (ползунок на панели инструментов).
    var color = RGBA.black
    var opacity: Float = 1

    /// Чем карандаш красит пиксели. Цвет предумножен на альфу, поэтому
    /// непрозрачность умножает все четыре канала.
    private var paint: RGBA {
        color * opacity
    }
//< editor-paint

    init(width: Int, height: Int) {
//> editor-clear
        bitmap = Bitmap(width: width, height: height, fill: .clear)
//< editor-clear
    }

    /// Кнопка нажата: ставим первую точку.
    func beginStroke(x: Int, y: Int) {
//> editor-blend
        bitmap.blend(x: x, y: y, color: paint)
//< editor-blend
        lastPoint = (x, y)
    }

    /// Мышь сдвинулась: соединяем отрезком предыдущую точку с новой.
    func continueStroke(x: Int, y: Int) {
        guard let last = lastPoint else { return }
//> editor-line-paint
        bitmap.drawLine(x0: last.x, y0: last.y, x1: x, y1: y, color: paint)
//< editor-line-paint
        lastPoint = (x, y)
    }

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
