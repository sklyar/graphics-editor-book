//> cgimage
import CoreGraphics
import Foundation
import Raster

extension Bitmap {
    /// Упаковывает пиксели в CGImage — изображение, которое умеет показывать macOS.
    public func makeCGImage() -> CGImage? {
        let bytes = rgba8()
        guard
            let provider = CGDataProvider(data: Data(bytes) as CFData),
            let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)
        else {
            return nil
        }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
//< cgimage

//> from-cgimage
    /// Переводит любой CGImage в наш формат: Core Graphics сам перерисует его
    /// в 8-битный RGB в пространстве sRGB. Прозрачные места ложатся на белый фон.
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
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ) else {
                return false
            }
            let rect = CGRect(x: 0, y: 0, width: width, height: height)
            context.setFillColor(gray: 1, alpha: 1)
            context.fill(rect)
            context.draw(cgImage, in: rect)
            return true
        }
        guard drawn else { return nil }
        // Что окажется в четвёртом байте формата noneSkipLast, формат не обещает.
        // Пиксели у нас непрозрачные: записываем 255 сами.
        for i in stride(from: 3, to: bytes.count, by: 4) {
            bytes[i] = 255
        }
        self.init(width: width, height: height, rgba8: bytes)
    }
}
//< from-cgimage
