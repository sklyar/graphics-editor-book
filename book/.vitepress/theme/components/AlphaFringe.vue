<script setup lang="ts">
// Chapter 6 figure: why averaging needs premultiplied alpha. A hard-edged red disc on a fully
// transparent background (transparent pixels store color 0, 0, 0) is downscaled 2× by averaging
// 2×2 blocks. Averaging straight-alpha values pulls the black of the transparent pixels into the
// edge, so the edge turns dark when shown over white. Averaging premultiplied values keeps the
// red pure and only lowers the alpha. Both results are composited over white for display.
type Px = { r: number; g: number; b: number; a: number }

const N = 24
const radius = 9.5
const center = N / 2

// Source: pixel centers inside the disc are opaque red, the rest is transparent "black".
const source: Px[][] = Array.from({ length: N }, (_, y) =>
  Array.from({ length: N }, (_, x) => {
    const dx = x + 0.5 - center
    const dy = y + 0.5 - center
    return dx * dx + dy * dy <= radius * radius ? { r: 1, g: 0, b: 0, a: 1 } : { r: 0, g: 0, b: 0, a: 0 }
  }),
)

// Average each 2×2 block. Straight: average the stored values as they are. Premultiplied:
// multiply by alpha, average, then divide back for display.
function downscale(premultiplied: boolean): Px[][] {
  const M = N / 2
  return Array.from({ length: M }, (_, y) =>
    Array.from({ length: M }, (_, x) => {
      const block = [source[2 * y][2 * x], source[2 * y][2 * x + 1], source[2 * y + 1][2 * x], source[2 * y + 1][2 * x + 1]]
      const k = (p: Px) => (premultiplied ? p.a : 1)
      const sum = block.reduce(
        (s, p) => ({ r: s.r + p.r * k(p), g: s.g + p.g * k(p), b: s.b + p.b * k(p), a: s.a + p.a }),
        { r: 0, g: 0, b: 0, a: 0 },
      )
      const avg = { r: sum.r / 4, g: sum.g / 4, b: sum.b / 4, a: sum.a / 4 }
      if (premultiplied && avg.a > 0) return { r: avg.r / avg.a, g: avg.g / avg.a, b: avg.b / avg.a, a: avg.a }
      return avg
    }),
  )
}

// Composite a straight-alpha pixel over white and return a CSS color.
function overWhite(p: Px): string {
  const c = (v: number) => Math.round((v * p.a + (1 - p.a)) * 255)
  return `rgb(${c(p.r)}, ${c(p.g)}, ${c(p.b)})`
}

const size = 168
const panels = [
  { title: 'исходник 24 × 24', pixels: source },
  { title: 'среднее прямой альфы', pixels: downscale(false) },
  { title: 'среднее предумноженной', pixels: downscale(true) },
]
</script>

<template>
  <div class="kwidget fringe">
    <div v-for="panel in panels" :key="panel.title" class="panel">
      <svg :viewBox="`0 0 ${size} ${size}`" :width="size" :height="size" shape-rendering="crispEdges" role="img" :aria-label="panel.title">
        <rect x="0" y="0" :width="size" :height="size" fill="#fff" />
        <template v-for="(row, y) in panel.pixels" :key="y">
          <rect
            v-for="(p, x) in row"
            :key="x"
            :x="(x * size) / row.length"
            :y="(y * size) / row.length"
            :width="size / row.length"
            :height="size / row.length"
            :fill="overWhite(p)"
          />
        </template>
      </svg>
      <p>{{ panel.title }}</p>
    </div>
  </div>
</template>

<style scoped>
.fringe {
  display: flex;
  flex-wrap: wrap;
  gap: 1em 1.5em;
  justify-content: center;
}
.panel {
  text-align: center;
}
.panel svg {
  display: block;
  border: 1px solid var(--vp-c-divider);
}
.panel p {
  margin: 0.4em 0 0;
  font-size: 0.9em;
  color: var(--vp-c-text-2);
}
</style>
