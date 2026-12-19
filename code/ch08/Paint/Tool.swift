/// Инструмент рисования. Строка — название на панели инструментов.
enum Tool: String, CaseIterable, Identifiable {
    case pencil = "Карандаш"
    case brush = "Кисть"
//> tool-eraser
    case eraser = "Ластик"
//< tool-eraser

    /// Identifiable: SwiftUI различает варианты в списке по этому значению.
    var id: Self { self }
}
