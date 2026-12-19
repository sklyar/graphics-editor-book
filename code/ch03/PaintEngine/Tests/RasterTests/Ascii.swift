//> ascii
import Raster

extension Bitmap {
    /// Изображение как текст: «#» — чёрный пиксель, «.» — любой другой.
    /// Строки разделены переводом строки. Удобно сравнивать в тестах.
    func ascii() -> String {
        var rows: [String] = []
        for y in 0..<height {
            var row = ""
            for x in 0..<width {
                row += self[x, y] == .black ? "#" : "."
            }
            rows.append(row)
        }
        return rows.joined(separator: "\n")
    }
}
//< ascii
