//> editor
import Raster

/// Состояние редактора: изображение, которое мы рисуем.
final class Editor {
    var bitmap: Bitmap

    init(width: Int, height: Int) {
        bitmap = Bitmap(width: width, height: height)
    }

    /// Ставит чёрную точку в пиксель (x, y).
    func plot(x: Int, y: Int) {
        bitmap.plot(x: x, y: y, color: .black)
    }
}
//< editor
