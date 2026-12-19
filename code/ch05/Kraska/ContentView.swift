//> content-view
import SwiftUI

struct ContentView: View {
    let editor: Editor

    var body: some View {
        CanvasView(editor: editor)
            .frame(minWidth: 480, minHeight: 360)
    }
}
//< content-view
