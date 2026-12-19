import SwiftUI
//> content-imports
import Raster
import RasterPlatform
//< content-imports

struct ContentView: View {
    /// @Bindable даёт привязки ($editor.opacity) к свойствам @Observable-модели.
    @Bindable var editor: Editor
    /// Видна ли панель настроек справа. Это состояние окна, а не документа.
    @State private var showsSettings = true

//> content-color-binding
    /// Системная палитра работает с CGColor, а редактор — с RGBA в кодах sRGB.
    /// Привязка переводит туда и обратно.
    private var colorBinding: Binding<CGColor> {
        Binding(
            get: { editor.color.cgColor },
            set: { if let color = RGBA(cgColor: $0) { editor.color = color } }
        )
    }
//< content-color-binding

    var body: some View {
        CanvasView(editor: editor)
            .frame(minWidth: 480, minHeight: 360)
            .toolbar {
                ToolbarItem {
                    Picker("Инструмент", selection: $editor.tool) {
                        ForEach(Tool.allCases) { tool in
                            Text(tool.rawValue).tag(tool)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                ToolbarItem {
                    Button("Настройки", systemImage: "sidebar.right") {
                        showsSettings.toggle()
                    }
                }
            }
            .inspector(isPresented: $showsSettings) {
                Form {
                    Section("Кисть") {
                        LabeledSlider(title: "Размер", value: $editor.brushSize, range: 1...100) {
                            "\(Int($0.rounded())) px"
                        }
                        LabeledSlider(title: "Жёсткость", value: $editor.hardness, range: 0...1) {
                            "\(Int(($0 * 100).rounded()))%"
                        }
                        LabeledSlider(title: "Поток", value: $editor.flow, range: 0.01...1) {
                            "\(Int(($0 * 100).rounded()))%"
                        }
                    }
                    // Ластик стирает той же кистью, поэтому её настройки нужны и ему.
                    .disabled(editor.tool == .pencil)
                    Section("Краска") {
//> content-color
                        ColorPicker("Цвет", selection: colorBinding, supportsOpacity: false)
//< content-color
                        LabeledSlider(title: "Непрозрачность", value: $editor.opacity, range: 0...1) {
                            "\(Int(($0 * 100).rounded()))%"
                        }
                    }
//> content-linear
                    Section("Смешивание") {
                        Toggle("В линейном свете", isOn: $editor.linearLight)
                    }
//< content-linear
                }
                .formStyle(.grouped)
                .inspectorColumnWidth(min: 300, ideal: 320, max: 420)
            }
    }
}
