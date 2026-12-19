//> content-view
import SwiftUI

struct ContentView: View {
    /// @Bindable даёт привязки ($editor.opacity) к свойствам @Observable-модели.
    @Bindable var editor: Editor

    var body: some View {
        CanvasView(editor: editor)
            .frame(minWidth: 480, minHeight: 360)
            .toolbar {
                ToolbarItem {
                    HStack {
                        Text("Непрозрачность")
                        Slider(value: $editor.opacity, in: 0...1)
                            .frame(width: 140)
                        Text("\(Int((editor.opacity * 100).rounded()))%")
                            .monospacedDigit()
                            .frame(width: 40, alignment: .trailing)
                    }
                    .padding(.horizontal, 8)
                }
            }
    }
}
//< content-view
