//> editor
import Foundation
import Observation
import Raster
import RasterPlatform

/// Состояние редактора: изображение, его файл и текущий мазок.
/// @Observable: SwiftUI и наш холст сами узнают, когда меняется изображение.
@Observable
final class Editor {
    var bitmap: Bitmap

    /// Файл, из которого изображение открыто или куда сохранено в последний раз.
    private(set) var fileURL: URL?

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
        fileURL = url
    }

    /// Сохраняет изображение в PNG.
    func save(to url: URL) throws {
        try bitmap.writePNG(to: url)
        fileURL = url
    }
}
//< editor-files
