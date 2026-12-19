/// Инструмент рисования. Строка — название на панели инструментов.
enum Tool: String, CaseIterable, Identifiable {
    case pencil = "Карандаш"
    case brush = "Кисть"
    case eraser = "Ластик"

    /// Identifiable: SwiftUI различает варианты в списке по этому значению.
    var id: Self { self }
}
