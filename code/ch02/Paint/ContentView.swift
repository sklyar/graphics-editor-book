//> content-view
import SwiftUI
import Raster

struct ContentView: View {
    @State private var editor = Editor(width: 512, height: 384)

    var body: some View {
        CanvasView(editor: editor)
            .frame(width: CGFloat(editor.bitmap.width), height: CGFloat(editor.bitmap.height))
    }
}
//< content-view
