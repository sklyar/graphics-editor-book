import AppKit
import SwiftUI
import Raster

// Checks undo the way the Edit menu does it: the full ContentView in a window, a stroke through the
// canvas, then the undo:/redo: actions sent along the responder chain (target nil), not called on
// the UndoManager directly.
// Usage: tools/harness/run.sh ch08 tools/harness/ch08-undo-menu.swift
let editor = Editor(width: 200, height: 100)
let hosting = NSHostingController(rootView: ContentView(editor: editor))
hosting.sceneBridgingOptions = [.toolbars, .title]
let window = NSWindow(contentViewController: hosting)
window.setContentSize(NSSize(width: 1000, height: 700))
NSApp.setActivationPolicy(.regular)
window.makeKeyAndOrderFront(nil)
func spin() { RunLoop.main.run(until: Date().addingTimeInterval(0.3)) }
spin()
func find(_ view: NSView) -> CanvasNSView? {
    if let canvas = view as? CanvasNSView { return canvas }
    for sub in view.subviews { if let found = find(sub) { return found } }
    return nil
}
let canvas = find(window.contentView!)!
print("canvas found; editor has the window's undo manager:", editor.undoManager != nil && editor.undoManager === window.undoManager)
editor.beginStroke(at: Point(x: 20, y: 50))
editor.continueStroke(to: Point(x: 180, y: 50))
editor.endStroke()
spin()
let painted = editor.bitmap
print("after stroke, pixel (100, 50) alpha:", painted[100, 50].a)
print("key window:", NSApp.keyWindow != nil, "first responder:", type(of: window.firstResponder!))
// Without an active app there is no key window; walk the same chain from the first responder.
let undone = window.firstResponder!.tryToPerform(Selector(("undo:")), with: nil)
spin()
print("undo: handled:", undone, "pixel alpha now:", editor.bitmap[100, 50].a)
let redone = window.firstResponder!.tryToPerform(Selector(("redo:")), with: nil)
spin()
print("redo: handled:", redone, "same as painted:", editor.bitmap == painted)
_ = canvas

// ⌘Z in the middle of a stroke: the unfinished stroke is removed first, and nothing comes back later.
editor.beginStroke(at: Point(x: 20, y: 20))
editor.continueStroke(to: Point(x: 180, y: 20))
_ = window.firstResponder!.tryToPerform(Selector(("undo:")), with: nil)
editor.continueStroke(to: Point(x: 180, y: 70))
editor.endStroke()
spin()
let clean = (0..<100).allSatisfy { y in (0..<200).allSatisfy { x in editor.bitmap[x, y].a == 0 } }
print("undo mid-stroke leaves a clean image:", clean, "— can undo further:", window.undoManager!.canUndo)
