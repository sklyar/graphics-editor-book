# Research: computer graphics expert (2026-12-19)

Independent proposal from a subagent playing a senior CG engineer. Kept as input for later
chapters. Decisions that follow from it are in `docs/architecture.md`; where we disagree, the
architecture document wins. Claims marked [unverified] were not checked by the agent.

## Headline positions

- Own pixel buffers, own CPU rasterization/compositing, ImageIO for codecs, Core Text only for
  glyph outlines/layout. SwiftUI + NSView canvas.
- Float working math from the moment alpha appears. UInt8 math in Swift traps on overflow, needs
  `UInt8(clamping:)`/`&+`, loses precision at low alpha.
- Load-bearing things missing from a naive plan: tiled storage, stroke buffer for brushes,
  selection as coverage mask, value-type document with CoW tiles (undo almost free).
- Put display behind a presenter boundary (document + view transform + dirty rect) so Metal later
  swaps the presenter, not the canvas. Tag the CGImage as sRGB.
- Keep the engine out of SwiftUI state: SwiftUI sees only coarse metadata (layer list, tool).

## Data model

- Working color `SIMD4<Float>` premultiplied linear. Storage Float32 early, Float16 with tiles.
- sRGB taught as planned refactor: chapters before the gamma chapter treat values as encoded
  "display numbers"; gamma chapter shows artifacts (dark band at red/green soft overlap; 1px
  black/white checker downscaled to 128 instead of ~188; blur darkens) and moves decode/encode to
  four boundaries: file load, file save, color picker, display. Analogy: sRGB is like UTF-8,
  decode at the boundary.
- All pixel access through load/store on a surface API from chapter 1 so the refactor is cheap.
- Premultiplied from the first alpha chapter (show straight-alpha "over" with division first).
  Straight alpha bites: fringes in bilinear/blur, divisions in compositing; CGBitmapContext rejects
  8-bit non-premultiplied RGBA (QA1037). Color adjustments must un-premultiply first.
- Linear is not always "right": Paint.NET stores straight sRGB and blends there; Photoshop blends
  in gamma space by default; W3C blend modes are on stored values. Rule for the book: linear for
  physical operations (resampling, blur, AA coverage, opacity); perceptual (sRGB/OKLab) for
  human-facing parameters (curves, tolerance, gradients, picker axes). Blend modes in linear here;
  "gamma-space blending" toggle as exercise.
- Coordinates: top-left origin, y down. Pixel (i,j) is a sample at (i+0.5, j+0.5); footprint
  [i,i+1)x[j,j+1). Geometry is continuous Float; never round mouse positions before
  rasterization. Name spaces: document pixels, view points, backing pixels. Metal later: NDC y-up,
  texture coords y-down.
- Flat buffer first, planned tiles refactor before undo. 64x64 tiles, `[Tile?]` (nil = transparent),
  tile = final class + `isKnownUniquelyReferenced` CoW. Tiles give sparse memory, dirty tracking,
  undo sharing, partial GPU upload. Rule: tiles for storage, flat scratch buffers (with halo) for
  computation — filters never see tile boundaries.
- Layers `{tiles, opacity, blendMode, visible, name}`. W3C separable formula
  `Cs' = (1−αb)·Cs + αb·B(Cb,Cs)` then source-over, premultiplied. Modes: Normal, Multiply,
  Screen, Overlay, Darken, Lighten, Difference, Additive. Cut groups, layer masks, non-separable
  modes. Below/above-active-layer caches. Checkerboard only in presenter.
- Selection = single-channel coverage mask, same tiling. Shape/lasso from path rasterizer, wand
  from flood fill. Marching ants = marching squares at 0.5. Every paint op multiplies coverage by
  mask.
- View transform = scale + translate (no view rotation). Zoom-in nearest + pixel grid; zoom-out
  needs proper minification (CG interpolation first, own mipmaps later, then Metal).

## Algorithms

- Lines: DDA → Bresenham for aliased pencil (matches Paint.NET pencil). Wu as sidebar (dead end:
  no thickness/caps). AA thick lines: SDF capsule `coverage = clamp(0.5 − (dist(p,seg) − w/2),0,1)`,
  reappears in Metal shader.
- Brush: dab = SDF circle, `smoothstep(r·hardness, r)`. Spacing 10–25% of diameter, carry leftover
  distance. Linear then Catmull-Rom interpolation. `NSEvent.isMouseCoalescingEnabled = false`;
  `event.pressure`. Stroke buffer: dabs accumulate into a single-channel mask
  `a += d·flow·(1−a)`; preview = original ⊕ color × mask × opacity from pre-stroke tiles; commit on
  mouse-up. Without it: self-crossing darkens at opacity<1. Show bug first, then fix.
- Eraser: destination-out `layer × (1 − mask·opacity)`. Erases to transparent on every layer.
- One rasterizer: aliased scanline polygon fill (edge list, active edges, even-odd + nonzero via
  winding) → AA by 4–16 sub-scanlines with fractional span ends (Skia-like supersampling).
  Optional sidebar: signed-area accumulator (font-rs, stb_truetype v2; nonzero-ish only).
  Béziers via de Casteljau + adaptive flattening; ellipse = 4 cubics (κ≈0.5523). Strokes = union of
  segment quads + round-join disks under nonzero. Skip miter joins, dashes, midpoint ellipse.
- Flood fill: recursive (stack overflow; secondary threads 512 KB [unverified]) → explicit stack →
  scanline span fill (Smith 1979 / Heckbert 1990). Output a mask (bucket, wand, global fill share
  code). Tolerance in OKLab + alpha. Soft tolerance band for AA edges.
- Color picker: HSV wheel on sRGB-encoded values (HSV on linear values is a common bug). One
  section on OKLab/OKLCH. Skip HSL and CIELAB derivations.
- Transforms: 3x3 affine, inverse mapping from destination pixel centers. Nearest → bilinear (on
  premultiplied) → bicubic (Keys a=−0.5 or Mitchell). Always transform from original (floating
  selection keeps source + matrix). Downscale: show aliasing/moiré → box → separable filter with
  support scaled by 1/scale (Lanczos-3/Mitchell) → mipmaps for zoomed-out view.
- Filters: convolution with border modes; box blur running sums; separable Gaussian; 3 box passes
  ≈ Gaussian (Wells 1986, Kovesi 2010); unsharp mask; Sobel; per-pixel adjustments; levels/curves
  via 1D LUT from monotone cubic (Fritsch–Carlson) + histogram; on encoded un-premultiplied values.
- Text: CTLine/CTRun → glyphs+positions; `CTFontCreatePathForGlyph` → `CGPath.applyWithBlock`;
  flatten, fill nonzero with own rasterizer. Explain missing hinting; linear AA makes dark-on-light
  text thin. Text commits to pixels.
- Undo: Document = struct of layers holding tile refs; undo entry = previous Document value.
  32 KB per Float16 tile; budget by memory, not steps. Reject command-log replay for raster ops.

## Testing

- Tiny ASCII-art expected images for 8x8 cases (Bresenham, fill rules, span fill).
- Golden images stored losslessly (16-bit PNG or raw float), per-pixel tolerance (≤1/255 after
  encode) + budget of differing pixels; attach diff image; record mode.
- Properties: coverage sum = analytic area; two triangles sharing an edge sum to exactly 1 (no
  seams); integer translation bit-exact; `over` associative (premultiplied); transparent is
  identity; sRGB decode/encode round trip identity for 256 values; 8-bit→Float16→8-bit exact;
  blur preserves premultiplied sum; running-sum box = naive; separable Gaussian = 2D; 90° rotations
  exact; flood fill 4-connected; random actions + undo-all + redo-all bit-identical.
- Differential tests: fast vs naive, tiled vs flat, GPU vs CPU; 256x supersampling oracle for disks.
- Pitfalls: FMA contraction/vectorization differences; Metal fast-math; Core Text outlines change
  across macOS versions (bundle a font); ImageIO applies gAMA/ICC conversions; rounding; parallel
  reduction order.

## Performance (estimates)

- Debug 10–100x slower for pixel loops → engine `-O` even in Debug.
- Naive Swift (Array subscripts, bounds/exclusivity checks, accidental CoW) 5–20x slower than
  unsafe row spans.
- With dirty rects, painting cost does not depend on canvas size. Without them, full recomposite
  4K x 10 layers ≈ 100 ms per event (good "feel the pain" demo).
- Worth teaching: Release, unsafe rows/`Span`, dirty rects, tiles, layer caches, sRGB LUTs,
  `concurrentPerform`, `SIMD4<Float>`. Distractions: NEON, fixed-point /255 tricks, `-Ounchecked`,
  vImage (only as reference), fine-grained GCD.

## GPU part

1. MTKView presenter: quad, view transform in vertex shader, composite as rgba16Float texture,
   nearest when zoomed in, mipmapped trilinear when zoomed out (`generateMipmaps`), checkerboard and
   grid in fragment shader. CAMetalLayer extendedLinearSRGB [verify pairing].
2. GPU compositing: texture per layer, dirty tiles via `replace(region:)`, blend modes as shader
   functions; programmable blending (`[[color(0)]]`) on Apple silicon. CPU engine = test oracle.
3. Compute filters: threadgroups, separable blur with threadgroup memory, readback; watch
   fastMath defaults; GPU frame capture.
4. Optional: GPU brush dabs as instanced quads; discussion CPU vs GPU as source of truth.

## Cut / add

Cut: layer groups/masks, non-separable modes, view rotation, miter/dashes, editable text layers,
hinting, CMYK, full ICC, clone/heal. Add: gradients + dithering, histogram/levels/curves, OKLab,
marching squares, color-management basics, floating selection.

## References

Porter & Duff 1984; Blinn "Compositing Part 1" 1994; Smith Tech Memo 4 (1995) and 6 ("A Pixel Is
Not a Little Square"); W3C Compositing and Blending Level 1; Mitchell & Netravali 1988; Keys 1981;
IEC 61966-2-1 (sRGB); Ottosson OKLab 2020; Poynton "Digital Video and HD"; Bresenham 1965; Wu 1991;
Smith "Tint Fill" 1979; Heckbert "A Seed Fill Algorithm" (Graphics Gems I, 1990); Levien font-rs
2016; stb_truetype v2; FreeType ftgrays.c; Wells 1986; Kovesi 2010; Fritsch & Carlson 1980;
Andersson et al. FLIP 2020; Burger & Burge "Digital Image Processing"; Marschner & Shirley
"Fundamentals of Computer Graphics"; Apple Metal Feature Set Tables; WWDC20 10631.
