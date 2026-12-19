# Research: native macOS developer (2026-12-19)

Independent proposal from a subagent playing a senior macOS developer. [verified] means the agent
built or ran it on this machine (M1 Pro, macOS 27.2, Xcode 27.2, Swift 6.4.2). Decisions that
follow from it are in `docs/architecture.md`.

## Project structure

- Hand-written Xcode project (objectVersion 77, one `PBXFileSystemSynchronizedRootGroup` for the
  app folder, `XCLocalSwiftPackageReference` + `XCSwiftPackageProductDependency`) + local Swift
  package for the engine. [verified] `xcodebuild -list` auto-creates schemes; `xcodebuild build`
  produces a signed (`CODE_SIGN_IDENTITY = "-"`), sandboxed app with a generated Info.plist. Adding
  files never touches the pbxproj (synchronized folder). Not verified: opening in the Xcode GUI.
- Current "macOS App" template [verified from template plists]: `SWIFT_VERSION = 5.0`,
  `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`,
  `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES`, `ENABLE_APP_SANDBOX = YES`,
  `ENABLE_USER_SELECTED_FILES = readonly`, `GENERATE_INFOPLIST_FILE`, `ENABLE_PREVIEWS`. Document
  App template: `SWIFT_VERSION = 6.0`, readwrite. Chapter 1 must tell the reader to switch to Swift 6
  and Read/Write user-selected files, and add the local package.
- Pure SwiftPM executable with SwiftUI `App` [verified]: builds, but `Bundle.main.bundleIdentifier
  == nil`, activation policy `.prohibited`: no Dock icon, no menu bar, window never active;
  `DocumentGroup` opens no window. Rejected.

## Concurrency

- Engine package: Swift 6 mode, no default isolation (nonisolated). App target: template MainActor
  default. Engine types are structs, `public` types explicitly `Sendable`, engine functions
  synchronous.
- Trap [verified]: an app-target type conforming to an engine protocol gets a main-actor-isolated
  conformance (SE-0470); using it off-main fails ("main actor-isolated conformance ... cannot be
  used in @concurrent context"). Fixes: put tools/filters in the engine, or make engine protocols
  refine `Sendable`, or `nonisolated struct`.
- Approachable concurrency: `nonisolated async` runs on the caller's actor (SE-0461). Use
  `@concurrent` to leave the main actor [verified]:
  `@concurrent func applyInBackground(_ f: some Filter, to b: Bitmap) async -> Bitmap`.
  Introduce in the first slow-filter chapter: `@concurrent` → cancellation → progress.
- `DispatchQueue.concurrentPerform` over row bands; `nonisolated(unsafe) let p = buf` silences
  capture warnings [verified]. Memory-bound ops gain little (invert 4096²: 1.38 → 0.98 ms).
- References: WWDC25 "Embracing Swift concurrency", WWDC24 "Migrate your app to Swift 6", SE-0466,
  SE-0461, SE-0470.

## Displaying the buffer

- RGBA8 premultiplied sRGB: `CGImageAlphaInfo.premultipliedLast`, 8 bpc, `bytesPerRow = w*4`,
  `CGColorSpace(name: CGColorSpace.sRGB)`, `shouldInterpolate: false`. Never tag with the device
  color space; CA color-matches sRGB to P3. Convert `NSColor` with `usingColorSpace(.sRGB)`.
- `Data(pixels)` → `CGDataProvider(data:)` → `CGImage` → `layer.contents`, `magnificationFilter =
  .nearest` [verified]. 2048² copy + CGImage: 0.56 ms; CG draw into P3 context ≈ 1.8 ms. Do not
  give CG a pointer into a Swift Array without copying.
- Later: per-tile CALayers (256²) refreshing only dirty tiles; optionally IOSurface; Metal needed
  around 8K canvases or many layers at 120 Hz.
- Retina: 100% = one image pixel per device pixel; point scale = zoom / backingScaleFactor; react in
  `viewDidChangeBackingProperties`; snap with `backingAlignedRect`; `minificationFilter =
  .trilinear` when zoomed out.

## Canvas interaction

- Own viewport `struct Viewport { scale, offset }` in the engine (pure, testable). Not
  NSScrollView magnification (centering small docs needs NSClipView subclass, geometry opaque).
- `isFlipped = true`; `convert(event.locationInWindow, from: nil)` → `viewport.toCanvas`.
- `mouseDown/Dragged/Up`; no coalesced-touches API on AppKit; `NSEvent.isMouseCoalescingEnabled =
  false` during strokes [API present]. `event.pressure` (1.0 for mouse), `subtype == .tabletPoint`,
  `tilt`.
- Trackpad: `scrollWheel` (`hasPreciseScrollingDeltas`, `scrollingDeltaX/Y`), `magnify(with:)`,
  `smartMagnify`. Keys: `acceptsFirstResponder`, `keyDown/keyUp`, `flagsChanged`; menus via SwiftUI
  `Commands` + `.keyboardShortcut`.
- Cursors: `NSTrackingArea` + `cursorUpdate`; brush outline on a `CAShapeLayer` overlay.
- [verified] AppKit tracks `@Observable` reads inside `updateLayer()` and re-invokes it
  (4096 mutations → one extra `updateLayer`). WWDC25 "What's new in AppKit".
- Color wheel: rasterize with own engine, show via `Image(decorative:scale:)` + `DragGesture`.

## Documents, undo, files

- `DocumentGroup` from the file-I/O chapter onward. macOS 27 template generates a new class-based
  SwiftUI `Document` protocol (`@Observable` class, nonisolated reader/writer, `@concurrent`
  read/write, `@MainActor snapshot(contentType:)`, `apply(snapshot:previous:)`). [typechecks, not
  run]. New API, little community material. Fallback: `FileDocument`.
- Undo: engine owns history; tiles CoW; bridge to window `UndoManager` with one `registerUndo` per
  stroke. Full-layer snapshots: 16 MiB CoW copy ≈ 0.5 ms, 100 steps = 1.6 GB.
- ImageIO: `CGImageSourceCreateWithData`, `CGImageDestination`. Decode by drawing into own
  CGContext (normalizes CMYK, 16-bit, P3).
- Native layered format: package directory (`FileWrapper(directoryWithFileWrappers:)`) with
  `manifest.json` + `layer-N.png`, exported UTType conforming to `com.apple.package`.
- Sandbox: User Selected Files = Read/Write. App writes go to `~/Library/Containers/<id>/Data/tmp`.

## Text

[verified] `CTFontCreatePathForGlyph` → `CGPath.applyWithBlock` gives move/line/quad/cubic/close.
System fonts gave quadratics only; CFF OTF gives cubics — support both. `CTFontCreateWithName("SF
Pro")` silently falls back to Helvetica (use `NSFont.systemFont`, check
`CTFontCopyPostScriptName`). Emoji (sbix) return nil path. Use `CTLine`/`CTRun`
(`CTRunGetGlyphs`, `CTRunGetPositions`): "AVAWAY fi" → 8 glyphs (ligature + kerning). Glyph paths
are y-up.

## Performance [measured, 2048² RGBA8, M1 Pro]

| Operation | Debug -Onone | Release -O |
|---|---|---|
| fill (unsafe pointer) | 31 ms | 3.2 ms |
| src-over, `[UInt8]` subscripts | 448 ms | 9.9 ms |
| same, `withUnsafeMutableBufferPointer` | 92 ms | 9.2 ms |
| per-pixel `get/set(x,y)` API | 920 ms | 73 ms |
| `[SIMD4<Float>]` blend | 720–750 ms | 2.1 ms |

- Fix [verified]: `swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]` in the
  local package works with `swift build`, `swift test` and `xcodebuild`. Do not add `-wmo` (fails
  with the swift-build backend). Loops written in the -Onone caller stay slow: hot loops must live
  in the engine.
- CoW traps: `var l = doc.layers[0]; l.set(...)` copies the whole layer; mutate in place.

## Metal

- Xcode 27's Metal compiler is a separate component: `metal` fails with "missing Metal Toolchain;
  use: xcodebuild -downloadComponent MetalToolchain" [verified]. SwiftPM tries to compile
  `.process("x.metal")`, so builds fail until installed. Runtime `device.makeLibrary(source:)`
  works without the toolchain (~0.3 s) [verified]. Headless `MTLDevice` in `swift test` works
  [verified].

## Testing from CLI

- `swift test --package-path Engine` with Swift Testing [verified]; CoreText and ImageIO work
  headless.
- `screencapture -l` fails without Screen Recording permission [verified]. Use a Debug-only hook:
  `KRASKA_SNAPSHOT=1` → `bitmapImageRepForCachingDisplay` + `cacheDisplay(in:to:)` → PNG, then quit
  [verified works for a layer-backed view]. `ImageRenderer` does not render NSViewRepresentable.

## Swift concepts in project order (Go analogies)

1. Structs, value semantics — Swift arrays are values with CoW, not shared slices; use `inout`.
2. `let`/`var`, `mutating`, `inout` (closest Go: pointer receiver).
3. Optionals, `guard let`; no zero values.
4. Enums with associated values, exhaustive switch — no Go equivalent.
5. Protocols — declared conformance, not structural. `some P` ≈ generics, `any P` ≈ interface value.
6. Generics with associated types; specialization only with -O.
7. Closures, capture lists, `[weak self]`.
8. Classes, ARC — refcounting, cycles leak, deterministic `deinit`.
9. `throws`/`try`/`do-catch`.
10. Property wrappers and macros (`@State`, `@Observable`, `@Test`) as code generation.
11. Access control, modules, `@testable import`.
12. Unsafe pointers (performance chapter).
13. Concurrency: compile-time data-race safety via isolation and `Sendable`; `Task` ≈ goroutine;
    `@concurrent` = explicit "go off main"; actors rarely needed here.
