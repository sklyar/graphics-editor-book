import CoreGraphics
import Foundation
import Raster

//> cgimage
extension Bitmap {
    /// Упаковывает пиксели в CGImage — изображение, которое умеет показывать macOS.
    /// Для экрана берём предумноженную альфу, как в памяти: Core Animation смешивает слои
    /// именно в таком виде. Для файла — `straight: true`, «прямую» альфу.
    public func makeCGImage(straight: Bool = false) -> CGImage? {
        let bytes = rgba8(straight: straight)
        guard
            let provider = CGDataProvider(data: Data(bytes) as CFData),
            let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)
        else {
            return nil
        }
        let alpha: CGImageAlphaInfo = straight ? .last : .premultipliedLast
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: alpha.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
//< cgimage

//> from-cgimage
    /// Переводит любой CGImage в наш формат: Core Graphics сам перерисует его
    /// в 8-битный RGBA в пространстве sRGB с предумноженной альфой.
    public init?(cgImage: CGImage) {
        let width = cgImage.width
        let height = cgImage.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else {
                return false
            }
            // Память контекста — нули, то есть прозрачные пиксели: рисуем прямо на них.
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        self.init(width: width, height: height, rgba8: bytes)
    }
}
//< from-cgimage
