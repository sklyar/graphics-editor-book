// Brush dab coverage, the same as Brush.coverage(atDistance:) and Bitmap.stamp in chapter 7
// (code/ch07/KraskaEngine/Sources/Raster/Brush.swift). Swift computes in Float, so every Float
// operation here is rounded with Math.fround. tools/harness/ch07-dab-crosscheck compares the two.
const f = Math.fround

/** Coverage of a pixel whose center is `distance` away from the dab center: 0...1. */
export function dabCoverage(distance, diameter, hardness) {
  const radius = f(diameter / 2)
  const signed = f(distance - radius)
  const edge = Math.min(Math.max(f(0.5 - signed), 0), 1)
  if (!(hardness < 1)) return edge
  const inner = Math.min(f(radius * hardness), f(radius - 0.5))
  const outer = f(radius + 0.5)
  if (!(distance > inner)) return 1
  const t = Math.max(f(f(outer - distance) / f(outer - inner)), 0)
  const soft = f(f(t * t) * f(3 - f(2 * t)))
  return Math.min(edge, soft)
}

/** Coverage that Bitmap.stamp gives pixel (x, y) for a dab centered at (cx, cy) (Doubles). */
export function pixelCoverage(x, y, cx, cy, diameter, hardness) {
  const dx = f(x + 0.5 - cx)
  const dy = f(y + 0.5 - cy)
  const distance = f(Math.sqrt(f(f(dx * dx) + f(dy * dy))))
  return dabCoverage(distance, f(diameter), f(hardness))
}
