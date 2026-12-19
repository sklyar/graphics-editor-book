//> brush-tests-supersampling
import Testing
import Raster

/// Точное покрытие пикселя (x, y) фигурой: доля точек сетки samples × samples внутри
/// пикселя, для которых `inside` возвращает true.
func supersampledCoverage(x: Int, y: Int, samples: Int = 16, inside: (Double, Double) -> Bool) -> Float {
    var hits = 0
    for sy in 0..<samples {
        for sx in 0..<samples {
            let px = Double(x) + (Double(sx) + 0.5) / Double(samples)
            let py = Double(y) + (Double(sy) + 0.5) / Double(samples)
            if inside(px, py) {
                hits += 1
            }
        }
    }
    return Float(hits) / Float(samples * samples)
}
//< brush-tests-supersampling

//> brush-tests-edge
@Test(arguments: [2, 5.5, 20])
func hardDabMatchesExactCoverage(radius: Float) {
    // Центр нарочно не в узле сетки и не в центре пикселя.
    let center = Point(x: 30.3, y: 30.7)
    var bitmap = Bitmap(width: 64, height: 64, fill: .clear)
    bitmap.stamp(Brush(diameter: 2 * radius), at: center, color: .black)
    for y in 0..<64 {
        for x in 0..<64 {
            let exact = supersampledCoverage(x: x, y: y, samples: 32) { px, py in
                let dx = px - center.x
                let dy = py - center.y
                return dx * dx + dy * dy <= Double(radius * radius)
            }
            // Альфа чёрного отпечатка на прозрачном фоне — это и есть покрытие.
            #expect(abs(bitmap[x, y].a - exact) < 0.07, "пиксель (\(x), \(y))")
        }
    }
}
//< brush-tests-edge

//> brush-tests-area
@Test(arguments: [5.5, 20])
func hardDabAreaMatchesCircle(radius: Float) {
    var bitmap = Bitmap(width: 64, height: 64, fill: .clear)
    bitmap.stamp(Brush(diameter: 2 * radius), at: Point(x: 30.3, y: 30.7), color: .black)
    var area: Float = 0
    for y in 0..<64 {
        for x in 0..<64 {
            area += bitmap[x, y].a
        }
    }
    let circle = Float.pi * radius * radius
    #expect(abs(area - circle) / circle < 0.01)
}
//< brush-tests-area

//> brush-tests-profile
@Test(arguments: [0, 0.3, 0.7, 1])
func coverageFallsFromCenterToEdge(hardness: Float) {
    let brush = Brush(diameter: 20, hardness: hardness)
    #expect(brush.coverage(atDistance: 0) == 1)
    #expect(brush.coverage(atDistance: 10.5) == 0)
    // Чем дальше от центра, тем меньше краски — и никогда не больше.
    var previous: Float = 1
    for step in 0...110 {
        let k = brush.coverage(atDistance: Float(step) / 10)
        #expect(k <= previous)
        previous = k
    }
}

@Test func almostHardBrushKeepsSmoothEdge() {
    // Жёсткость 0.99 не должна давать край грубее, чем жёсткость 1:
    // в 0.2 пикселя за краем оба отпечатка ещё дают заметную краску.
    let almost = Brush(diameter: 20, hardness: 0.99).coverage(atDistance: 10.2)
    let hard = Brush(diameter: 20, hardness: 1).coverage(atDistance: 10.2)
    #expect(abs(almost - 0.216) < 0.001)
    #expect(abs(hard - 0.3) < 0.001)
}

@Test func stampNearBorderIsClipped() {
    // Отпечаток наполовину за краем: рисуется видимая часть, а не падение.
    var bitmap = Bitmap(width: 8, height: 8, fill: .clear)
    bitmap.stamp(Brush(diameter: 6), at: Point(x: 0, y: 4), color: .black)
    bitmap.stamp(Brush(diameter: 6), at: Point(x: -100, y: -100), color: .black)
    bitmap.stamp(Brush(diameter: 6), at: Point(x: 1e300, y: 4), color: .black)
    bitmap.stamp(Brush(diameter: 6), at: Point(x: .nan, y: 4), color: .black)
    bitmap.stamp(Brush(diameter: 6), at: Point(x: -.infinity, y: 4), color: .black)
    #expect(bitmap[0, 4].a == 1)
    #expect(bitmap[7, 4].a == 0)
}
//< brush-tests-profile

//> brush-tests-golden
@Test func dabsMatchGolden() throws {
    // Сверху — жёсткие отпечатки растущего размера, снизу — те же с жёсткостью 0.3.
    // Центры сдвигаются на доли пикселя: эталон заметит любую ошибку в половинке пикселя.
    var bitmap = Bitmap(width: 72, height: 30, fill: .white)
    for (i, diameter) in [1, 2, 3.5, 6, 9, 13].enumerated() {
        let x = 3 + Double(i) * 12 + Double(i) * 0.2
        bitmap.stamp(Brush(diameter: Float(diameter)), at: Point(x: x, y: 7.3), color: .black)
        bitmap.stamp(Brush(diameter: Float(diameter), hardness: 0.3), at: Point(x: x, y: 22.6), color: .black)
    }
    try expectMatchesGolden(bitmap, "dabs")
}
//< brush-tests-golden
