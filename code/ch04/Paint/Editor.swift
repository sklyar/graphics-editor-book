import Raster

/// Состояние редактора: изображение и текущий мазок.
final class Editor {
//> editor-revision
    /// Изображение. Любое его изменение увеличивает `revision`.
    var bitmap: Bitmap {
        didSet { revision += 1 }
    }

    /// Номер версии изображения: по нему холст понимает, что картинку пора пересобрать.
    private(set) var revision = 0
//< editor-revision

    /// Последняя точка мазка. nil — кнопка мыши не нажата.
    private var lastPoint: (x: Int, y: Int)?

    init(width: Int, height: Int) {
        bitmap = Bitmap(width: width, height: height)
    }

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
}
