import AppKit
import SwiftUI

/// Холст: показывает изображение редактора и принимает события мыши.
final class CanvasNSView: NSView {
    let editor: Editor

    init(editor: Editor) {
        self.editor = editor
        super.init(frame: .zero)
        wantsLayer = true
        layer?.magnificationFilter = .nearest
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) не поддерживается")
    }

    // Ось y направлена вниз, как строки нашего изображения.
    override var isFlipped: Bool { true }

    // Мы сами задаём содержимое слоя, а не рисуем через draw(_:).
    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.contents = editor.bitmap.makeCGImage()
    }

//> canvas-mouse
    override func mouseDown(with event: NSEvent) {
        let (x, y) = pixel(at: event)
        editor.beginStroke(x: x, y: y)
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        let (x, y) = pixel(at: event)
        editor.continueStroke(x: x, y: y)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        editor.endStroke()
    }

    /// Пиксель изображения под курсором.
    private func pixel(at event: NSEvent) -> (x: Int, y: Int) {
        // Координаты события — в системе окна. Переводим в систему нашего вида.
        let point = convert(event.locationInWindow, from: nil)
        // Пиксель (x, y) занимает квадрат [x, x+1) × [y, y+1): округляем вниз.
        return (Int(point.x.rounded(.down)), Int(point.y.rounded(.down)))
    }
}
//< canvas-mouse

/// Обёртка, которая позволяет вставить наш NSView в интерфейс SwiftUI.
struct CanvasView: NSViewRepresentable {
    let editor: Editor

    func makeNSView(context: Context) -> CanvasNSView {
        CanvasNSView(editor: editor)
    }

    func updateNSView(_ nsView: CanvasNSView, context: Context) {}
}
