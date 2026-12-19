<script setup lang="ts">
// Interactive dab coverage on a pixel grid. Drag the dab center (it moves continuously, not by
// whole pixels). Three ways to shade a pixel: "center inside" (naive, 0 or 1), "by distance"
// (the formula of chapter 7, from ../lib/brush.mjs, bit-exact with the Swift code) and "exact"
// (area inside the circle, supersampled 16×16, for comparison only).
import { computed, ref } from 'vue'
import { pixelCoverage } from '../lib/brush.mjs'

const props = withDefaults(
  defineProps<{ cols?: number; rows?: number; cell?: number; diameter?: number; hardness?: number }>(),
  { cols: 12, rows: 9, cell: 34, diameter: 5, hardness: 1 },
)

const center = ref({ x: props.cols / 2 + 0.3, y: props.rows / 2 - 0.2 })
const diameter = ref(props.diameter)
const hardness = ref(props.hardness)
const mode = ref<'naive' | 'distance' | 'exact'>('distance')
const showNumbers = ref(false)
const svg = ref<SVGSVGElement | null>(null)
// The pointer that drags the dab; other fingers are ignored.
const dragging = ref<number | null>(null)

const W = computed(() => props.cols * props.cell)
const H = computed(() => props.rows * props.cell)
const radius = computed(() => diameter.value / 2)

function exactCoverage(x: number, y: number): number {
  const n = 16
  const r2 = radius.value * radius.value
  let hits = 0
  for (let sy = 0; sy < n; sy++)
    for (let sx = 0; sx < n; sx++) {
      const dx = x + (sx + 0.5) / n - center.value.x
      const dy = y + (sy + 0.5) / n - center.value.y
      if (dx * dx + dy * dy <= r2) hits++
    }
  return hits / (n * n)
}

function coverage(x: number, y: number): number {
  const { x: cx, y: cy } = center.value
  if (mode.value === 'naive') {
    const dx = x + 0.5 - cx
    const dy = y + 0.5 - cy
    return dx * dx + dy * dy <= radius.value * radius.value ? 1 : 0
  }
  if (mode.value === 'exact') return exactCoverage(x, y)
  return pixelCoverage(x, y, cx, cy, diameter.value, hardness.value)
}

const cells = computed(() => {
  const out: { x: number; y: number; k: number }[] = []
  for (let y = 0; y < props.rows; y++) for (let x = 0; x < props.cols; x++) out.push({ x, y, k: coverage(x, y) })
  return out
})
const total = computed(() => cells.value.reduce((s, c) => s + c.k, 0))
const area = computed(() => Math.PI * radius.value * radius.value)

function pointAt(ev: PointerEvent) {
  const r = svg.value!.getBoundingClientRect()
  const x = (((ev.clientX - r.left) / r.width) * W.value) / props.cell
  const y = (((ev.clientY - r.top) / r.height) * H.value) / props.cell
  return { x: Math.min(props.cols, Math.max(0, x)), y: Math.min(props.rows, Math.max(0, y)) }
}
function down(ev: PointerEvent) {
  if (dragging.value !== null) return
  dragging.value = ev.pointerId
  center.value = pointAt(ev)
  svg.value!.setPointerCapture(ev.pointerId)
  ev.preventDefault()
}
function move(ev: PointerEvent) {
  if (ev.pointerId === dragging.value) center.value = pointAt(ev)
}
function up(ev: PointerEvent) {
  if (ev.pointerId !== dragging.value) return
  dragging.value = null
  if (svg.value?.hasPointerCapture(ev.pointerId)) svg.value.releasePointerCapture(ev.pointerId)
}

// Decide by the rounded text, so 0.003 shows nothing and 0.998 shows "1" like its neighbours.
function label(k: number): string {
  const s = k.toFixed(2)
  return s === '0.00' ? '' : s === '1.00' ? '1' : s.replace(/^0/, '')
}
</script>

<template>
  <div class="kwidget dab-coverage">
    <svg
      ref="svg"
      :viewBox="`0 0 ${W} ${H}`"
      :width="W"
      :height="H"
      @pointerdown="down"
      @pointermove="move"
      @pointerup="up"
      @pointercancel="up"
      @lostpointercapture="(ev: PointerEvent) => { if (ev.pointerId === dragging) dragging = null }"
    >
      <rect v-for="c in cells" :key="`b${c.x},${c.y}`" :x="c.x * cell" :y="c.y * cell" :width="cell" :height="cell" class="cell" />
      <rect
        v-for="c in cells"
        :key="`f${c.x},${c.y}`"
        :x="c.x * cell"
        :y="c.y * cell"
        :width="cell"
        :height="cell"
        :fill-opacity="c.k"
        class="paint"
      />
      <template v-if="showNumbers">
        <text
          v-for="c in cells"
          :key="`t${c.x},${c.y}`"
          :x="(c.x + 0.5) * cell"
          :y="(c.y + 0.5) * cell + 4"
          :class="['num', { light: c.k > 0.55 }]"
        >
          {{ label(c.k) }}
        </text>
      </template>
      <circle
        v-for="c in cells"
        :key="`d${c.x},${c.y}`"
        :cx="(c.x + 0.5) * cell"
        :cy="(c.y + 0.5) * cell"
        r="1.6"
        class="center"
      />
      <circle :cx="center.x * cell" :cy="center.y * cell" :r="radius * cell" class="outline" />
      <circle :cx="center.x * cell" :cy="center.y * cell" r="5" class="handle" />
    </svg>
    <div class="kwidget-controls">
      <label><input v-model="mode" type="radio" value="naive" /> центр пикселя внутри</label>
      <label><input v-model="mode" type="radio" value="distance" /> по расстоянию (наш код)</label>
      <label><input v-model="mode" type="radio" value="exact" /> точная площадь</label>
      <label><input v-model="showNumbers" type="checkbox" /> числа</label>
    </div>
    <div class="kwidget-controls">
      <label>диаметр <input v-model.number="diameter" type="range" min="1" max="9" step="0.25" /> {{ diameter.toFixed(2) }}</label>
      <label v-if="mode === 'distance'">
        жёсткость <input v-model.number="hardness" type="range" min="0" max="1" step="0.05" /> {{ hardness.toFixed(2) }}
      </label>
    </div>
    <div class="kwidget-controls">
      <span>центр ({{ center.x.toFixed(2) }}, {{ center.y.toFixed(2) }})</span>
      <span>сумма покрытий {{ total.toFixed(2) }}, площадь круга πr² = {{ area.toFixed(2) }}</span>
    </div>
  </div>
</template>

<style scoped>
.dab-coverage svg {
  cursor: crosshair;
  touch-action: none;
}
.cell {
  fill: var(--vp-c-bg);
  stroke: var(--vp-c-divider);
  stroke-width: 1;
}
.paint {
  /* Paint in the text color: dark in the light theme, light in the dark theme. */
  fill: var(--vp-c-text-1);
  pointer-events: none;
}
.center {
  fill: #3e7bd6;
  pointer-events: none;
}
.outline {
  fill: none;
  stroke: #e5484d;
  stroke-width: 1.5;
  pointer-events: none;
}
.handle {
  fill: #e5484d;
  stroke: var(--vp-c-bg);
  stroke-width: 2;
  pointer-events: none;
}
.num {
  fill: var(--vp-c-text-1);
  font: 10px var(--vp-font-family-mono);
  text-anchor: middle;
  pointer-events: none;
}
.num.light {
  fill: var(--vp-c-bg);
}
</style>
