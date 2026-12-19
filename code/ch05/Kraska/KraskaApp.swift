//> app
import SwiftUI

@main
struct KraskaApp: App {
    /// Один редактор на всё приложение: окно одно, и меню работает с ним же.
    @State private var editor = Editor(width: 800, height: 600)

    var body: some Scene {
        Window("Краска", id: "main") {
            ContentView(editor: editor)
        }
        .defaultSize(width: 1000, height: 720)
        .windowResizability(.contentMinSize)
        .commands {
            FileCommands(editor: editor)
        }
    }
}
//< app
