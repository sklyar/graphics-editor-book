//> file-commands
import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Пункты меню «Файл»: открыть, сохранить, сохранить как.
struct FileCommands: Commands {
    let editor: Editor

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Открыть…") { open() }
                .keyboardShortcut("o")
        }
        CommandGroup(replacing: .saveItem) {
            Button("Сохранить") { save() }
                .keyboardShortcut("s")
            Button("Сохранить как…") { saveAs() }
                .keyboardShortcut("s", modifiers: [.command, .shift])
        }
    }
//< file-commands

//> file-panels
    private func open() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        perform { try editor.open(url) }
    }

    /// Сохраняет в тот же файл, если это PNG. Иначе спрашивает, куда сохранить.
    private func save() {
        if let url = editor.fileURL, url.pathExtension.lowercased() == "png" {
            perform { try editor.save(to: url) }
        } else {
            saveAs()
        }
    }

    private func saveAs() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = editor.fileURL?.deletingPathExtension().lastPathComponent ?? "Без названия"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        perform { try editor.save(to: url) }
    }

    /// Выполняет действие и показывает ошибку, если она случилась.
    private func perform(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}
//< file-panels
