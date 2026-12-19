//> gamma-tests
import Foundation
import Testing
import Raster
import RasterPlatform

@Test func knownValues() {
    #expect(SRGB.decode(0) == 0)
    #expect(SRGB.decode(1) == 1)
    // Код 0.5 — это лишь пятая часть света белого, а половина света — код 0.735.
    #expect(abs(SRGB.decode(0.5) - 0.2140) < 0.0001)
    #expect(abs(SRGB.encode(0.5) - 0.7354) < 0.0001)
}

@Test func allByteCodesSurviveRoundTrip() {
    // Любой из 256 кодов файла: в линейный свет и обратно — тот же код.
    for code in 0...255 {
        let value = Float(code) / 255
        let back = SRGB.encode(SRGB.decode(value))
        #expect(abs(back - value) < 1e-5, "код \(code)")
    }
}

@Test func curveIsContinuousAtTheJoint() {
    // Прямой участок и степенной стыкуются: по обе стороны порога почти одно значение.
    let below = SRGB.decode(0.04045)
    let above = SRGB.decode(0.04046)
    #expect(abs(above - below) < 1e-5)
}

@Test func alphaIsNotEncoded() {
    // Полупрозрачный серый: кодируется цвет, альфа остаётся долей площади.
    let codes = RGBA(r: 0.5, g: 0.5, b: 0.5) * 0.5
    let light = codes.linearized()
    #expect(light.a == 0.5)
    #expect(abs(light.r - 0.2140 * 0.5) < 0.0001)
    let back = light.srgbEncoded()
    #expect(abs(back.r - codes.r) < 1e-6 && back.a == codes.a)
}

@Test func redOverGreenMixesToYellowInLinearLight() {
    // Красный с альфой 0.5 поверх зелёного: в кодах sRGB середина — бурая (0.5, 0.5),
    // в линейном свете — жёлтая: каждый канал получает половину света, код 0.735.
    let red = RGBA(r: 1, g: 0, b: 0) * 0.5
    let green = RGBA(r: 0, g: 1, b: 0)
    let inCodes = red.over(green)
    let inLight = red.linearized().over(green.linearized()).srgbEncoded()
    #expect(inCodes.r == 0.5 && inCodes.g == 0.5)
    #expect(abs(inLight.r - 0.7354) < 0.0001 && abs(inLight.g - 0.7354) < 0.0001)
}

@Test func fileRoundTripThroughLinearLight() throws {
    // Коды из файла → линейный свет → обратно в коды → файл.
    // Непрозрачные пиксели возвращаются байт в байт, полупрозрачный — с точностью до шага.
    // Код байта — ровно то число, которое даёт чтение файла: k / 255.
    func code(_ k: Int) -> Float { Float(k) / 255 }
    let byte = code(1)
    var codes = Bitmap(width: 4, height: 2, fill: .clear)
    codes[0, 0] = RGBA(r: code(255), g: code(128), b: code(51))
    codes[1, 0] = RGBA(r: code(17), g: code(3), b: code(250))
    codes[2, 1] = RGBA(r: code(51), g: code(102), b: code(153)) * code(64)
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("kraska-gamma.png")
    try codes.linearized().srgbEncoded().writePNG(to: url)
    let loaded = try Bitmap(contentsOf: url)
    #expect(loaded[0, 0] == codes[0, 0])
    #expect(loaded[1, 0] == codes[1, 0])
    #expect(loaded[3, 1] == .clear)
    let a = codes[2, 1]
    let b = loaded[2, 1]
    #expect(abs(a.r - b.r) <= byte && abs(a.g - b.g) <= byte && abs(a.b - b.b) <= byte && a.a == b.a)
}
//< gamma-tests
