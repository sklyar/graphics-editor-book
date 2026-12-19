//> patch
extension Bitmap {
    /// Копия прямоугольного куска изображения.
    public func cropped(to rect: PixelRect) -> Bitmap {
        var patch = Bitmap(width: rect.width, height: rect.height)
        for y in 0..<rect.height {
            for x in 0..<rect.width {
                patch[x, y] = self[rect.x + x, rect.y + y]
            }
        }
        return patch
    }

    /// Кладёт кусок обратно: пиксели `patch` заменяют пиксели с левым верхним углом в (x, y).
    public mutating func paste(_ patch: Bitmap, x: Int, y: Int) {
        for py in 0..<patch.height {
            for px in 0..<patch.width {
                self[x + px, y + py] = patch[px, py]
            }
        }
    }
}
//< patch
