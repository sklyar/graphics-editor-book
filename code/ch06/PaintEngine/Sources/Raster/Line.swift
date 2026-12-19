extension Bitmap {
    /// Отрезок методом DDA: идём по длинной оси с шагом в один пиксель,
    /// по короткой — с дробным шагом, и округляем.
    public mutating func drawLineDDA(x0: Int, y0: Int, x1: Int, y1: Int, color: RGBA) {
        let steps = max(abs(x1 - x0), abs(y1 - y0))
        if steps == 0 {
            plot(x: x0, y: y0, color: color)
            return
        }
        let stepX = Float(x1 - x0) / Float(steps)
        let stepY = Float(y1 - y0) / Float(steps)
        var x = Float(x0)
        var y = Float(y0)
        for _ in 0...steps {
            plot(x: Int(x.rounded()), y: Int(y.rounded()), color: color)
            x += stepX
            y += stepY
        }
    }

    /// Отрезок алгоритмом Брезенхема: только целые числа, без деления и округления.
    public mutating func drawLine(x0: Int, y0: Int, x1: Int, y1: Int, color: RGBA) {
        let dx = abs(x1 - x0)
        let dy = abs(y1 - y0)
        let stepX = x1 >= x0 ? 1 : -1
        let stepY = y1 >= y0 ? 1 : -1
        var x = x0
        var y = y0
        if dx >= dy {
            // Пологий отрезок: на каждом шаге x меняется, y — иногда.
            var error = 2 * dy - dx
            for _ in 0...dx {
//> line-blend
                blend(x: x, y: y, color: color)
//< line-blend
                if error > 0 {
                    y += stepY
                    error -= 2 * dx
                }
                error += 2 * dy
                x += stepX
            }
        } else {
            // Крутой отрезок: то же самое, но оси меняются ролями.
            var error = 2 * dx - dy
            for _ in 0...dy {
//> line-blend-steep
                blend(x: x, y: y, color: color)
//< line-blend-steep
                if error > 0 {
                    x += stepX
                    error -= 2 * dy
                }
                error += 2 * dx
                y += stepY
            }
        }
    }
}
