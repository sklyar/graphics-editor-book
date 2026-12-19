//> canvas-nsview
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
//< canvas-nsview

//> canvas-layer
    // Ось y направлена вниз, как строки нашего изображения.
    override var isFlipped: Bool { true }

    // Мы сами задаём содержимое слоя, а не рисуем через draw(_:).
    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.contents = editor.bitmap.makeCGImage()
    }
//< canvas-layer

//> canvas-mouse
    override func mouseDown(with event: NSEvent) {
        paint(at: event)
    }

    override func mouseDragged(with event: NSEvent) {
        paint(at: event)
    }
//< canvas-mouse

//> canvas-paint
    private func paint(at event: NSEvent) {
        // Координаты события — в системе окна. Переводим в систему нашего вида.
        let point = convert(event.locationInWindow, from: nil)
        // Пиксель (x, y) занимает квадрат [x, x+1) × [y, y+1): округляем вниз.
        let x = Int(point.x.rounded(.down))
        let y = Int(point.y.rounded(.down))
        editor.plot(x: x, y: y)
        needsDisplay = true
    }
}
//< canvas-paint

//> canvas-representable
/// Обёртка, которая позволяет вставить наш NSView в интерфейс SwiftUI.
struct CanvasView: NSViewRepresentable {
    let editor: Editor

    func makeNSView(context: Context) -> CanvasNSView {
        CanvasNSView(editor: editor)
    }

    func updateNSView(_ nsView: CanvasNSView, context: Context) {}
}
//< canvas-representable
