import Foundation
import Observation
import Raster
import RasterPlatform

/// Состояние редактора: изображение, его файл и текущий мазок.
/// @Observable: SwiftUI и наш холст сами узнают, когда меняется изображение.
@Observable
final class Editor {
    /// Изображение. Любое его изменение увеличивает `revision`.
    var bitmap: Bitmap {
        didSet { revision += 1 }
    }

    /// Номер версии изображения: по нему холст понимает, что картинку пора пересобрать.
    private(set) var revision = 0

    /// Файл, в который мы уже сохраняли это изображение. Открытый файл сюда не попадает:
    /// «Сохранить» не должна молча перезаписать оригинал (наш PNG теряет 16 бит и P3).
    private(set) var fileURL: URL?

    /// Имя, которое предложить при первом сохранении.
    private(set) var suggestedName = "Без названия"

//> editor-stroke-state
    /// Мазок, который сейчас рисуется. nil — кнопка мыши не нажата.
    /// Интерфейсу он не нужен, поэтому за ним не следим.
    @ObservationIgnored private var stroke: Stroke?
    /// Инструмент, которым рисуется этот мазок: по нему назовём пункт отмены.
    @ObservationIgnored private var strokeTool = Tool.brush

    /// Список отмены окна. Его даёт холст, когда попадает в окно.
    @ObservationIgnored weak var undoManager: UndoManager?
//< editor-stroke-state

    /// Чем рисуем.
    var tool = Tool.brush

    /// Размер кисти в пикселях документа и жёсткость её края.
    var brushSize: Float = 20
    var hardness: Float = 0.8
//> editor-flow
    /// Поток: сколько краски кисть добавляет за один проход.
    var flow: Float = 1
//< editor-flow

    private var brush: Brush {
        Brush(diameter: brushSize, hardness: hardness)
    }

    /// Цвет краски и её непрозрачность (ползунок на панели настроек).
//> editor-paint-gone
    var color = RGBA.black
    var opacity: Float = 1

//< editor-paint-gone
    init(width: Int, height: Int) {
        bitmap = Bitmap(width: width, height: height, fill: .clear)
    }

//> editor-stroke
    /// Кнопка нажата: начинаем мазок.
    func beginStroke(at point: Point) {
        // Прошлый мазок не закончился (отпускание кнопки потерялось) — заканчиваем его.
        endStroke()
        // switch, а не два «?:»: добавим инструмент — компилятор покажет это место.
        let tip: StrokeTip
        let paint: StrokePaint
        switch tool {
        case .pencil:
            tip = .pencil
            paint = .color(color)
        case .brush:
            tip = .brush(brush)
            paint = .color(color)
        case .eraser:
            tip = .brush(brush)
            paint = .erase
        }
        stroke = Stroke(
            tip: tip, paint: paint, opacity: opacity, flow: flow,
            start: point, on: &bitmap
        )
        strokeTool = tool
    }

    /// Мышь сдвинулась: мазок продолжается.
    func continueStroke(to point: Point) {
        stroke?.move(to: point, on: &bitmap)
    }

    /// Кнопка отпущена: мазок закончен, его можно отменить.
    func endStroke() {
        guard let stroke else { return }
        self.stroke = nil
        // Мазок ничего не изменил (весь за краем или с непрозрачностью 0) — отменять нечего.
        guard let rect = stroke.bounds, stroke.opacity > 0 else { return }
        registerUndo(restoring: stroke.before.cropped(to: rect), at: rect)
        undoManager?.setActionName(strokeTool.rawValue)
    }
//< editor-stroke

//> editor-undo
    /// Запоминает, как отменить изменение: вернуть в прямоугольник `rect` пиксели `patch`.
    /// Отмена сама регистрирует обратное действие — так получается «Повторить».
    private func registerUndo(restoring patch: Bitmap, at rect: PixelRect) {
        undoManager?.registerUndo(withTarget: self) { editor in
            // ⌘Z посреди мазка: сначала убираем недорисованный мазок целиком.
            editor.cancelStroke()
            let current = editor.bitmap.cropped(to: rect)
            editor.bitmap.paste(patch, x: rect.x, y: rect.y)
            editor.registerUndo(restoring: current, at: rect)
        }
    }

    /// Возвращает изображение к состоянию до текущего мазка и забывает мазок.
    private func cancelStroke() {
        guard let stroke else { return }
        self.stroke = nil
        if let rect = stroke.bounds {
            bitmap.paste(stroke.before.cropped(to: rect), x: rect.x, y: rect.y)
        }
    }
//< editor-undo

    /// Открывает изображение из файла вместо текущего.
    func open(_ url: URL) throws {
        bitmap = try Bitmap(contentsOf: url)
//> editor-open-undo
        // Старые записи отмены и недорисованный мазок относятся к другому изображению —
        // может быть, другого размера.
        undoManager?.removeAllActions(withTarget: self)
        stroke = nil
//< editor-open-undo
        fileURL = nil
        suggestedName = url.deletingPathExtension().lastPathComponent
    }

    /// Сохраняет изображение в PNG.
    func save(to url: URL) throws {
        try bitmap.writePNG(to: url)
        fileURL = url
        suggestedName = url.deletingPathExtension().lastPathComponent
    }
}
