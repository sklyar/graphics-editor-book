import Foundation
import ImageIO
import UniformTypeIdentifiers
import Raster

/// Что может пойти не так при чтении и записи файлов изображений.
public enum ImageFileError: Error, Equatable {
    case cannotRead(URL)
    case cannotDecode(URL)
    case cannotEncode
    case cannotWrite(URL)
}

extension Bitmap {
    /// Читает изображение из файла: PNG, JPEG и всё, что понимает ImageIO.
    public init(contentsOf url: URL) throws(ImageFileError) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw .cannotRead(url)
        }
        // Фотографии часто хранят пиксели так, как их записала камера, и отдельно — метку
        // ориентации EXIF («повернуть на 90°»). Миниатюра с поворотом (WithTransform)
        // учитывает эту метку, а без ограничения размера получается во всю величину картинки.
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ] as CFDictionary
        guard
            let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options),
            let bitmap = Bitmap(cgImage: image)
        else {
            throw .cannotDecode(url)
        }
        self = bitmap
    }

    /// Записывает изображение в файл PNG.
    public func writePNG(to url: URL) throws(ImageFileError) {
//> write-straight
        // PNG хранит прямую альфу. Делим на альфу сами, во Float: если отдать ImageIO
        // предумноженные байты, почти прозрачные пиксели потеряют цвет при делении.
        guard let image = makeCGImage(straight: true) else {
//< write-straight
            throw .cannotEncode
        }
        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL, UTType.png.identifier as CFString, 1, nil
        ) else {
            throw .cannotWrite(url)
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw .cannotWrite(url)
        }
    }
}

extension ImageFileError: LocalizedError {
    /// Текст, который увидит человек в окне с ошибкой.
    public var errorDescription: String? {
        switch self {
        case .cannotRead(let url):
            "Не удалось открыть файл «\(url.lastPathComponent)»."
        case .cannotDecode(let url):
            "Файл «\(url.lastPathComponent)» не похож на изображение."
        case .cannotEncode:
            "Не удалось подготовить изображение к записи."
        case .cannotWrite(let url):
            "Не удалось записать файл «\(url.lastPathComponent)»."
        }
    }
}
