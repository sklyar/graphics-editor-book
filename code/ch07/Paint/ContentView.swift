import SwiftUI

struct ContentView: View {
    /// @Bindable даёт привязки ($editor.opacity) к свойствам @Observable-модели.
    @Bindable var editor: Editor
//> content-settings-state
    /// Видна ли панель настроек справа. Это состояние окна, а не документа.
    @State private var showsSettings = true
//< content-settings-state

    var body: some View {
        CanvasView(editor: editor)
            .frame(minWidth: 480, minHeight: 360)
            .toolbar {
//> content-toolbar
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
//< content-toolbar
            }
//> content-inspector
            .inspector(isPresented: $showsSettings) {
                Form {
                    Section("Кисть") {
                        LabeledSlider(title: "Размер", value: $editor.brushSize, range: 1...100) {
                            "\(Int($0.rounded())) px"
                        }
                        LabeledSlider(title: "Жёсткость", value: $editor.hardness, range: 0...1) {
                            "\(Int(($0 * 100).rounded()))%"
                        }
                    }
                    .disabled(editor.tool != .brush)
                    Section("Краска") {
                        LabeledSlider(title: "Непрозрачность", value: $editor.opacity, range: 0...1) {
                            "\(Int(($0 * 100).rounded()))%"
                        }
                    }
                }
                .formStyle(.grouped)
                .inspectorColumnWidth(min: 300, ideal: 320, max: 420)
            }
//< content-inspector
    }
}
