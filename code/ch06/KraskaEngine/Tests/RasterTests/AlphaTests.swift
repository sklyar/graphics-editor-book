//> alpha-tests
import Testing
import Raster

/// Красный с альфой 0.5: предумноженный, поэтому r = 0.5, а не 1.
let halfRed = RGBA(r: 1, g: 0, b: 0) * 0.5

@Test func opaqueCoversEverything() {
    #expect(RGBA.black.over(.white) == .black)
    #expect(RGBA.black.over(halfRed) == .black)
}

@Test func clearChangesNothing() {
    #expect(RGBA.clear.over(.white) == .white)
    #expect(RGBA.clear.over(halfRed) == halfRed)
}

@Test func halfRedOverWhiteIsPink() {
    #expect(halfRed.over(.white) == RGBA(r: 1, g: 0.5, b: 0.5))
}

@Test func halfRedOverClearStaysHalfRed() {
    // На прозрачном фоне цвет не темнеет: пиксель просто остаётся полупрозрачным.
    #expect(halfRed.over(.clear) == halfRed)
    #expect(halfRed.over(.clear).unpremultiplied() == RGBA(r: 1, g: 0, b: 0, a: 0.5))
}

@Test(arguments: [
    (RGBA.white * 0.3, halfRed, RGBA(r: 0, g: 0.2, b: 0.9) * 0.7),
    (halfRed, RGBA(r: 0.2, g: 0.5, b: 0.7) * 0.45, RGBA(r: 0.3, g: 0.9, b: 0.5) * 0.6),
    (RGBA(r: 0.1, g: 0.6, b: 0.3) * 0.9, RGBA(r: 0.7, g: 0.2, b: 0.4) * 0.35, RGBA(r: 0.8, g: 0.8, b: 0.1) * 0.4),
])
func overIsAssociative(a: RGBA, b: RGBA, c: RGBA) {
    // (a over b) over c и a over (b over c) — одно и то же с точностью до округления Float.
    let left = a.over(b).over(c)
    let right = a.over(b.over(c))
    for (l, r) in zip([left.r, left.g, left.b, left.a], [right.r, right.g, right.b, right.a]) {
        #expect(abs(l - r) < 1e-6)
    }
}

@Test func translucentLineDarkensWhereSegmentsMeet() {
    // Два отрезка с общим концом: в точке стыка цвет лёг дважды и пиксель темнее.
    var bitmap = Bitmap(width: 5, height: 1, fill: .clear)
    let gray = RGBA.black * 0.5
    bitmap.drawLine(x0: 0, y0: 0, x1: 2, y1: 0, color: gray)
    bitmap.drawLine(x0: 2, y0: 0, x1: 4, y1: 0, color: gray)
    #expect(bitmap[1, 0].a == 0.5)
    #expect(bitmap[2, 0].a == 0.75)
}
//< alpha-tests
