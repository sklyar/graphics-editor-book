//> stroke-tests-spacing
import Testing
import Raster

@Test func dabsAreEvenlySpaced() {
    var spacing = DabSpacing(start: Point(x: 0, y: 0), step: 2)
    // Путь 0 → 5 → 9 по оси x: отпечатки в 2, 4 | 6, 8 — остаток 1 перешёл во второй вызов.
    let first = spacing.advance(to: Point(x: 5, y: 0))
    let second = spacing.advance(to: Point(x: 9, y: 0))
    #expect(first.map(\.x) == [2, 4])
    #expect(second.map(\.x) == [6, 8])
}

@Test func spacingDoesNotDependOnEventSplit() {
    // Один и тот же путь: двумя событиями и сотней мелких.
    var coarse = DabSpacing(start: Point(x: 3, y: 4), step: 0.7)
    var fine = DabSpacing(start: Point(x: 3, y: 4), step: 0.7)
    let corner = Point(x: 40, y: 10)
    let end = Point(x: 25, y: 30)
    let coarseDabs = coarse.advance(to: corner) + coarse.advance(to: end)
    var fineDabs: [Point] = []
    for i in 1...50 {
        let t = Double(i) / 50
        fineDabs += fine.advance(to: Point(x: 3 + 37 * t, y: 4 + 6 * t))
    }
    for i in 1...50 {
        let t = Double(i) / 50
        fineDabs += fine.advance(to: Point(x: 40 - 15 * t, y: 10 + 20 * t))
    }
    #expect(coarseDabs.count == fineDabs.count)
    for (a, b) in zip(coarseDabs, fineDabs) {
        #expect(abs(a.x - b.x) < 1e-9 && abs(a.y - b.y) < 1e-9)
    }
}
//< stroke-tests-spacing

//> stroke-tests-buildup
/// Самая большая альфа на изображении.
func maxAlpha(_ bitmap: Bitmap) -> Float {
    var result: Float = 0
    for y in 0..<bitmap.height {
        for x in 0..<bitmap.width {
            result = max(result, bitmap[x, y].a)
        }
    }
    return result
}

@Test func translucentBrushStrokeDoesNotBuildUp() {
    // Мазок туда и обратно по одному месту, с непрозрачностью 0.3.
    var bitmap = Bitmap(width: 60, height: 20, fill: .clear)
    var stroke = Stroke(
        tip: .brush(Brush(diameter: 10)), paint: .color(.black), opacity: 0.3,
        start: Point(x: 10, y: 10), on: &bitmap
    )
    stroke.move(to: Point(x: 50, y: 10), on: &bitmap)
    stroke.move(to: Point(x: 10, y: 10.5), on: &bitmap)
    #expect(bitmap[30, 10].a == 0.3)
    #expect(maxAlpha(bitmap) <= 0.3)
}

@Test func translucentPencilJointsDoNotDarken() {
    // Ломаная карандашом с непрозрачностью 0.5: на стыках отрезков и в начале — те же 0.5.
    var bitmap = Bitmap(width: 24, height: 10, fill: .clear)
    var stroke = Stroke(
        tip: .pencil, paint: .color(.black), opacity: 0.5,
        start: Point(x: 1.5, y: 8.5), on: &bitmap
    )
    stroke.move(to: Point(x: 8.5, y: 1.5), on: &bitmap)
    stroke.move(to: Point(x: 15.5, y: 8.5), on: &bitmap)
    stroke.move(to: Point(x: 15.5, y: 8.5), on: &bitmap)
    #expect(bitmap[1, 8].a == 0.5)
    #expect(bitmap[8, 1].a == 0.5)
    #expect(bitmap[15, 8].a == 0.5)
    #expect(maxAlpha(bitmap) == 0.5)
}
//< stroke-tests-buildup

//> stroke-tests-split
@Test func strokeDoesNotDependOnEventSplit() {
    // Мягкий полупрозрачный мазок: два события против сорока.
    let brush = Brush(diameter: 9, hardness: 0.4)
    var coarse = Bitmap(width: 50, height: 30, fill: .white)
    var fine = coarse
    var a = Stroke(tip: .brush(brush), paint: .color(.black), opacity: 0.6, flow: 0.3,
                   start: Point(x: 5, y: 5), on: &coarse)
    a.move(to: Point(x: 45, y: 25), on: &coarse)
    var b = Stroke(tip: .brush(brush), paint: .color(.black), opacity: 0.6, flow: 0.3,
                   start: Point(x: 5, y: 5), on: &fine)
    for i in 1...40 {
        let t = Double(i) / 40
        b.move(to: Point(x: 5 + 40 * t, y: 5 + 20 * t), on: &fine)
    }
    for y in 0..<30 {
        for x in 0..<50 {
            #expect(abs(coarse[x, y].r - fine[x, y].r) < 1e-5, "пиксель (\(x), \(y))")
        }
    }
}
//< stroke-tests-split

//> stroke-tests-flow
@Test func flowBuildsUpTowardCoverage() {
    // Два отпечатка в одной точке с потоком 0.25: 0.25, затем 0.25 + 0.75 · 0.25.
    var mask = Mask(width: 9, height: 9)
    let brush = Brush(diameter: 6)
    mask.stamp(brush, at: Point(x: 4.5, y: 4.5), flow: 0.25)
    #expect(mask[4, 4] == 0.25)
    mask.stamp(brush, at: Point(x: 4.5, y: 4.5), flow: 0.25)
    #expect(mask[4, 4] == 0.4375)
    // Сколько ни повторяй, покрытие отпечатка не превысить: на краю оно меньше 1.
    let edge = brush.coverage(ofPixelX: 7, y: 4, center: Point(x: 4.5, y: 4.5))
    for _ in 0..<100 {
        mask.stamp(brush, at: Point(x: 4.5, y: 4.5), flow: 0.25)
    }
    #expect(mask[7, 4] <= edge)
    #expect(mask[4, 4] > 0.99)
}

@Test(arguments: [0.1, 0.3, 0.7])
func flowIsPaintPerPass(flow: Float) {
    // Один проход жёсткой кисти: середина мазка получает почти столько краски, сколько поток.
    // Чуть меньше: крайние из шестнадцати отпечатков задевают пиксель лишь краем.
    var bitmap = Bitmap(width: 80, height: 20, fill: .clear)
    var stroke = Stroke(tip: .brush(Brush(diameter: 12)), paint: .color(.black), opacity: 1,
                        flow: flow, start: Point(x: 5, y: 10), on: &bitmap)
    stroke.move(to: Point(x: 75, y: 10), on: &bitmap)
    #expect(abs(bitmap[40, 10].a - flow) < 0.02)
}

@Test func eraserRemovesAlpha() {
    var bitmap = Bitmap(width: 20, height: 20, fill: RGBA(r: 0.2, g: 0.4, b: 0.6))
    _ = Stroke(tip: .brush(Brush(diameter: 8)), paint: .erase, opacity: 1,
               start: Point(x: 5, y: 10), on: &bitmap)
    _ = Stroke(tip: .brush(Brush(diameter: 8)), paint: .erase, opacity: 0.5,
               start: Point(x: 15, y: 10), on: &bitmap)
    #expect(bitmap[5, 10] == .clear)
    // Половина краски ушла: все четыре канала предумноженного цвета — вдвое меньше.
    #expect(bitmap[15, 10] == RGBA(r: 0.2, g: 0.4, b: 0.6) * 0.5)
    #expect(bitmap[0, 0].a == 1)
}
//< stroke-tests-flow

//> stroke-tests-undo
@Test func beforePatchRestoresTheImage() throws {
    var bitmap = Bitmap(width: 40, height: 30, fill: .white)
    bitmap.drawLine(x0: 0, y0: 0, x1: 39, y1: 29, color: .black)
    let original = bitmap
    var stroke = Stroke(tip: .brush(Brush(diameter: 7)), paint: .color(.black), opacity: 1,
                        start: Point(x: 10, y: 20), on: &bitmap)
    stroke.move(to: Point(x: 30, y: 8), on: &bitmap)
    let rect = try #require(stroke.bounds)
    #expect(bitmap != original)
    bitmap.paste(stroke.before.cropped(to: rect), x: rect.x, y: rect.y)
    #expect(bitmap == original)
}
//< stroke-tests-undo
