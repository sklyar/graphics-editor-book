//> content-view
import SwiftUI
import Raster

struct ContentView: View {
    @State private var editor = Editor(width: 800, height: 600)

    var body: some View {
        CanvasView(editor: editor)
            .frame(minWidth: 480, minHeight: 360)
    }
}
//< content-view
