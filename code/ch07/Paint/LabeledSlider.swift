//> labeled-slider
import SwiftUI

/// Подпись, ползунок и значение в одну строку: так выглядит каждая настройка инструмента.
struct LabeledSlider: View {
    let title: String
    /// Привязка к значению, которое ползунок меняет. Само значение живёт в модели.
    @Binding var value: Float
    let range: ClosedRange<Float>
    /// Как показать значение: «20 px», «80%». Это замыкание — функция в свойстве.
    let format: (Float) -> String

    var body: some View {
        HStack {
            // Подписи одной ширины: ползунки в столбик начинаются ровно друг под другом.
            Text(title)
                .frame(width: 110, alignment: .leading)
            Slider(value: $value, in: range)
            Text(format(value))
                .monospacedDigit()
                .frame(width: 44, alignment: .trailing)
        }
    }
}
//< labeled-slider
