//> srgb
import CoreGraphics
import Foundation
import Raster

/// Кодирование sRGB: как число в канале связано с количеством света.
/// Код — то, что хранят файлы и получает экран; линейный свет — то, что складывается физически.
public enum SRGB {
    /// Из кода (0…1) в линейный свет (0…1).
    public static func decode(_ code: Float) -> Float {
        // Возле чёрного кривая — прямая: у обратной степенной функции наклон в нуле
        // бесконечный, и малейший шум в тёмном свете давал бы огромный скачок кода.
        code <= 0.04045 ? code / 12.92 : pow((code + 0.055) / 1.055, 2.4)
    }

    /// Из линейного света (0…1) в код (0…1). Обратное к decode.
    public static func encode(_ linear: Float) -> Float {
        linear <= 0.0031308 ? linear * 12.92 : 1.055 * pow(linear, 1 / 2.4) - 0.055
    }
}
//< srgb

//> srgb-rgba
extension RGBA {
    /// Предумноженный цвет в кодах sRGB → предумноженный цвет в линейном свете.
    /// Кодирование относится к цвету, а не к альфе: альфа — доля площади, её не трогаем.
    public func linearized() -> RGBA {
        let color = unpremultiplied()
        return RGBA(r: SRGB.decode(color.r), g: SRGB.decode(color.g), b: SRGB.decode(color.b)) * color.a
    }

    /// Обратное к linearized(): из линейного света в коды sRGB.
    public func srgbEncoded() -> RGBA {
        let color = unpremultiplied()
        return RGBA(r: SRGB.encode(color.r), g: SRGB.encode(color.g), b: SRGB.encode(color.b)) * color.a
    }
}

extension Bitmap {
    /// Вся картинка из кодов sRGB в линейный свет.
    public func linearized() -> Bitmap {
        mapPixels { $0.linearized() }
    }

    /// Вся картинка из линейного света в коды sRGB.
    public func srgbEncoded() -> Bitmap {
        mapPixels { $0.srgbEncoded() }
    }
}
//< srgb-rgba

//> srgb-cgcolor
extension RGBA {
    /// Цвет из системной палитры в кодах sRGB. Палитра может дать цвет из другого
    /// пространства (например, Display P3) — Core Graphics переведёт его в sRGB.
    public init?(cgColor: CGColor) {
        guard
            let srgb = CGColorSpace(name: CGColorSpace.sRGB),
            let converted = cgColor.converted(to: srgb, intent: .defaultIntent, options: nil),
            let c = converted.components, c.count >= 3
        else {
            return nil
        }
        // Цвета ярче, чем умеет sRGB, дают числа вне 0…1: прижимаем к краям.
        func clamp(_ v: CGFloat) -> Float { Float(min(max(v, 0), 1)) }
        self.init(r: clamp(c[0]), g: clamp(c[1]), b: clamp(c[2]))
    }

    /// Непрозрачный цвет в кодах sRGB как CGColor — для системной палитры.
    public var cgColor: CGColor {
        CGColor(srgbRed: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: 1)
    }
}
//< srgb-cgcolor
