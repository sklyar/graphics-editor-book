//> editor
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
    /// «Сохранить» не должна молча перезаписать оригинал (наш PNG теряет альфу, 16 бит, P3).
    private(set) var fileURL: URL?

    /// Имя, которое предложить при первом сохранении.
    private(set) var suggestedName = "Без названия"

    /// Последняя точка мазка. nil — кнопка мыши не нажата.
    /// Интерфейсу она не нужна, поэтому за ней не следим.
    @ObservationIgnored private var lastPoint: (x: Int, y: Int)?

    init(width: Int, height: Int) {
        bitmap = Bitmap(width: width, height: height)
    }
//< editor

//> editor-stroke
    /// Кнопка нажата: ставим первую точку.
    func beginStroke(x: Int, y: Int) {
        bitmap.plot(x: x, y: y, color: .black)
        lastPoint = (x, y)
    }

    /// Мышь сдвинулась: соединяем отрезком предыдущую точку с новой.
    func continueStroke(x: Int, y: Int) {
        guard let last = lastPoint else { return }
        bitmap.drawLine(x0: last.x, y0: last.y, x1: x, y1: y, color: .black)
        lastPoint = (x, y)
    }

    /// Кнопка отпущена: мазок закончен.
    func endStroke() {
        lastPoint = nil
    }
//< editor-stroke

//> editor-files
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
//< editor-files
