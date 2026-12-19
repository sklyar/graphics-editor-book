//> cgimage
import CoreGraphics
import Foundation
import Raster

extension Bitmap {
    /// Упаковывает пиксели в CGImage — изображение, которое умеет показывать macOS.
    func makeCGImage() -> CGImage? {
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
}
//< cgimage
