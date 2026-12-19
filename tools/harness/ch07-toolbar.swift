import AppKit
import SwiftUI

// Hosts the chapter's ContentView in a real window with SwiftUI toolbar bridging and reports which
// toolbar items are visible and which went to the overflow menu, at several window widths.
// Usage: tools/harness/run.sh ch07 tools/harness/ch07-toolbar.swift [snapshot.png]
let editor = Editor(width: 800, height: 600)
let hosting = NSHostingController(rootView: ContentView(editor: editor))
hosting.sceneBridgingOptions = [.toolbars, .title]
let window = NSWindow(contentViewController: hosting)
window.styleMask = [.titled, .closable, .resizable, .miniaturizable]
window.title = "Краска"
window.makeKeyAndOrderFront(nil)
func spin() { RunLoop.main.run(until: Date().addingTimeInterval(0.5)) }
for width in [1000.0, 800, 480] {
    window.setContentSize(NSSize(width: width, height: 720))
    spin()
    guard let toolbar = window.toolbar else { print("no toolbar"); exit(1) }
    let visible = Set((toolbar.visibleItems ?? []).map(\.itemIdentifier))
    let items = toolbar.items.filter { $0.itemIdentifier != .flexibleSpace && $0.itemIdentifier != .space }
    let hidden = items.filter { !visible.contains($0.itemIdentifier) }
    print("width \(Int(width)): \(items.count) items, \(items.count - hidden.count) visible, \(hidden.count) in overflow")
    for item in items {
        let w = item.view?.fittingSize.width ?? 0
        print("   \(visible.contains(item.itemIdentifier) ? "visible " : "OVERFLOW") \(item.itemIdentifier.rawValue.suffix(40)) ~\(Int(w)) pt")
    }
}

// Optional snapshot of the window content at the default width, to look at the settings panel.
if CommandLine.arguments.count > 1 {
    window.setContentSize(NSSize(width: 1000, height: 720))
    spin()
    let view = window.contentView!
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    print("content size", window.contentView!.frame.size, "min", window.contentMinSize)
}
