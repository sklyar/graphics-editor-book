//> golden-helper
import Foundation
import Testing
import Raster
import RasterPlatform

/// Папка с эталонными изображениями — рядом с этим файлом.
let goldenDirectory = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .appendingPathComponent("Golden")

/// Сравнивает изображение с эталоном Golden/<name>.png.
/// С переменной окружения KRASKA_RECORD_GOLDEN=1 вместо сравнения записывает новый эталон.
func expectMatchesGolden(_ bitmap: Bitmap, _ name: String, sourceLocation: SourceLocation = #_sourceLocation) throws {
    let url = goldenDirectory.appendingPathComponent("\(name).png")
    if ProcessInfo.processInfo.environment["KRASKA_RECORD_GOLDEN"] == "1" {
        try bitmap.writePNG(to: url)
        Issue.record("эталон \(name).png записан заново — проверьте его глазами", sourceLocation: sourceLocation)
        return
    }
    let expected = try Bitmap(contentsOf: url)
    #expect(bitmap.width == expected.width && bitmap.height == expected.height,
            "размер \(bitmap.width)×\(bitmap.height), в эталоне \(expected.width)×\(expected.height)",
            sourceLocation: sourceLocation)
    guard bitmap.width == expected.width && bitmap.height == expected.height else { return }
    // Файл хранит 8 бит на канал, поэтому сравниваем то, что в него попало бы.
    let different = zip(bitmap.rgba8(), expected.rgba8()).filter { $0 != $1 }.count
    #expect(different == 0, "отличаются \(different) байт", sourceLocation: sourceLocation)
}
//< golden-helper
