//> viewport-tests
import Testing
import Raster

/// Сравнение дробных чисел с допуском: точное равенство после деления и умножения не гарантировано.
func isClose(_ a: Point, _ b: Point, tolerance: Double = 1e-9) -> Bool {
    abs(a.x - b.x) <= tolerance && abs(a.y - b.y) <= tolerance
}

@Test func viewportRoundTrip() {
    let viewport = Viewport(scale: 3.5, offset: Point(x: -120.25, y: 40))
    for p in [Point(x: 0, y: 0), Point(x: 17.5, y: 3), Point(x: -8, y: 1000)] {
        #expect(isClose(viewport.toDocument(viewport.toView(p)), p))
    }
}

@Test func zoomKeepsAnchorInPlace() {
    var viewport = Viewport(scale: 2, offset: Point(x: 30, y: -10))
    let anchor = Point(x: 250, y: 180)
    let before = viewport.toDocument(anchor)
    viewport.zoom(to: 7, around: anchor)
    #expect(viewport.scale == 7)
    #expect(isClose(viewport.toDocument(anchor), before))
}

@Test func fittingCentersDocument() {
    let viewport = Viewport.fitting(
        documentWidth: 800, documentHeight: 600,
        viewWidth: 1000, viewHeight: 500, margin: 20
    )
    // Высота ограничивает: (500 − 40) / 600.
    #expect(abs(viewport.scale - 460.0 / 600.0) < 1e-12)
    let center = viewport.toView(Point(x: 400, y: 300))
    #expect(isClose(center, Point(x: 500, y: 250)))
}

@Test func alignOffsetSnapsToGrid() {
    var viewport = Viewport(scale: 4, offset: Point(x: 10.3, y: -2.2))
    viewport.alignOffset(step: 0.5)
    #expect(viewport.offset == Point(x: 10.5, y: -2))
}
//< viewport-tests
