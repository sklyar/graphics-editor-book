//> line-tests-ascii
import Testing
import Raster

@Test func gentleLine() {
    var bitmap = Bitmap(width: 8, height: 4)
    bitmap.drawLine(x0: 0, y0: 0, x1: 7, y1: 3, color: .black)
    #expect(bitmap.ascii() == """
        ##......
        ..##....
        ....##..
        ......##
        """)
}

@Test func steepLineGoingUp() {
    var bitmap = Bitmap(width: 3, height: 6)
    bitmap.drawLine(x0: 0, y0: 5, x1: 2, y1: 0, color: .black)
    #expect(bitmap.ascii() == """
        ..#
        ..#
        .#.
        .#.
        #..
        #..
        """)
}
//< line-tests-ascii

//> line-tests-properties
/// Отрезки во всех направлениях: из центра холста к точкам на границе квадрата.
func linesInAllDirections() -> [(x0: Int, y0: Int, x1: Int, y1: Int)] {
    var lines: [(x0: Int, y0: Int, x1: Int, y1: Int)] = []
    for t in -10...10 {
        lines.append((20, 20, 20 + t, 10))
        lines.append((20, 20, 20 + t, 30))
        lines.append((20, 20, 10, 20 + t))
        lines.append((20, 20, 30, 20 + t))
    }
    return lines
}

/// Координаты чёрных пикселей.
func blackPixels(_ bitmap: Bitmap) -> [(x: Int, y: Int)] {
    var result: [(x: Int, y: Int)] = []
    for y in 0..<bitmap.height {
        for x in 0..<bitmap.width where bitmap[x, y] == .black {
            result.append((x, y))
        }
    }
    return result
}

@Test(arguments: [false, true])
func lineProperties(useDDA: Bool) {
    for line in linesInAllDirections() {
        var bitmap = Bitmap(width: 41, height: 41)
        if useDDA {
            bitmap.drawLineDDA(x0: line.x0, y0: line.y0, x1: line.x1, y1: line.y1, color: .black)
        } else {
            bitmap.drawLine(x0: line.x0, y0: line.y0, x1: line.x1, y1: line.y1, color: .black)
        }
        // Оба конца закрашены.
        #expect(bitmap[line.x0, line.y0] == .black)
        #expect(bitmap[line.x1, line.y1] == .black)
        // Ровно один пиксель на каждый шаг по длинной оси: нет ни разрывов, ни лишних пикселей.
        let steps = max(abs(line.x1 - line.x0), abs(line.y1 - line.y0))
        #expect(blackPixels(bitmap).count == steps + 1)
    }
}
//< line-tests-properties
