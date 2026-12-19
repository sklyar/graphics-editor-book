<script setup lang="ts">
// Interactive line rasterization: drag the endpoints A and B; the grid shows which pixels
// Bresenham or DDA paints. The algorithms are in ../lib/lines.mjs and match the Swift code of ch. 3.
import { computed, ref } from 'vue'
import { bresenhamSteps, ddaLine } from '../lib/lines.mjs'

const props = withDefaults(
  defineProps<{
    cols?: number
    rows?: number
    cell?: number
    x0?: number
    y0?: number
    x1?: number
    y1?: number
    algorithm?: 'bresenham' | 'dda' | 'compare'
    table?: boolean
  }>(),
  { cols: 16, rows: 10, cell: 34, x0: 1, y0: 1, x1: 14, y1: 6, algorithm: 'bresenham', table: false },
)

const a = ref({ x: props.x0, y: props.y0 })
const b = ref({ x: props.x1, y: props.y1 })
const algorithm = ref(props.algorithm)
const showTable = ref(props.table)
const svg = ref<SVGSVGElement | null>(null)
const dragging = ref<'a' | 'b' | null>(null)

const W = computed(() => props.cols * props.cell)
const H = computed(() => props.rows * props.cell)

const bres = computed(() => bresenhamSteps(a.value.x, a.value.y, b.value.x, b.value.y))
const bresSet = computed(() => new Set(bres.value.steps.map((s) => `${s.x},${s.y}`)))
const ddaSet = computed(() => new Set(ddaLine(a.value.x, a.value.y, b.value.x, b.value.y).map(([x, y]) => `${x},${y}`)))

// For every cell: '' (empty), 'both', 'bres', 'dda'.
function kind(x: number, y: number): string {
  const key = `${x},${y}`
  const inB = bresSet.value.has(key)
  const inD = ddaSet.value.has(key)
  if (algorithm.value === 'bresenham') return inB ? 'both' : ''
  if (algorithm.value === 'dda') return inD ? 'both' : ''
  if (inB && inD) return 'both'
  if (inB) return 'bres'
  if (inD) return 'dda'
  return ''
}

const cells = computed(() => {
  const out: { x: number; y: number; k: string }[] = []
  for (let y = 0; y < props.rows; y++) for (let x = 0; x < props.cols; x++) out.push({ x, y, k: kind(x, y) })
  return out
})

const count = computed(() => {
  if (algorithm.value === 'dda') return ddaSet.value.size
  return bresSet.value.size
})
const differ = computed(() => {
  let n = 0
  for (const k of bresSet.value) if (!ddaSet.value.has(k)) n++
  return n
})

const dx = computed(() => b.value.x - a.value.x)
const dy = computed(() => b.value.y - a.value.y)

function cellAt(ev: PointerEvent) {
  const r = svg.value!.getBoundingClientRect()
  const px = ((ev.clientX - r.left) / r.width) * W.value
  const py = ((ev.clientY - r.top) / r.height) * H.value
  return {
    x: Math.min(props.cols - 1, Math.max(0, Math.floor(px / props.cell))),
    y: Math.min(props.rows - 1, Math.max(0, Math.floor(py / props.cell))),
  }
}

function down(ev: PointerEvent) {
  const c = cellAt(ev)
  // Take the nearest endpoint; a click on an empty cell moves the nearest endpoint there.
  const da = Math.hypot(c.x - a.value.x, c.y - a.value.y)
  const db = Math.hypot(c.x - b.value.x, c.y - b.value.y)
  dragging.value = da <= db ? 'a' : 'b'
  ;(dragging.value === 'a' ? a : b).value = c
  svg.value!.setPointerCapture(ev.pointerId)
  ev.preventDefault()
}
function move(ev: PointerEvent) {
  if (!dragging.value) return
  const c = cellAt(ev)
  const p = dragging.value === 'a' ? a : b
  if (p.value.x !== c.x || p.value.y !== c.y) p.value = c
}
function up(ev: PointerEvent) {
  dragging.value = null
  if (svg.value?.hasPointerCapture(ev.pointerId)) svg.value.releasePointerCapture(ev.pointerId)
}
function swap() {
  const t = a.value
  a.value = b.value
  b.value = t
}

const c = (v: number) => (v + 0.5) * props.cell
</script>

<template>
  <div class="kwidget line-raster">
    <svg
      ref="svg"
      :viewBox="`0 0 ${W} ${H}`"
      :width="W"
      :height="H"
      @pointerdown="down"
      @pointermove="move"
      @pointerup="up"
      @pointercancel="up"
    >
      <rect
        v-for="cl in cells"
        :key="`${cl.x},${cl.y}`"
        :x="cl.x * cell"
        :y="cl.y * cell"
        :width="cell"
        :height="cell"
        :class="['cell', cl.k]"
      />
      <circle v-for="cl in cells" :key="`d${cl.x},${cl.y}`" :cx="c(cl.x)" :cy="c(cl.y)" r="1.6" class="center" />
      <line :x1="c(a.x)" :y1="c(a.y)" :x2="c(b.x)" :y2="c(b.y)" class="ideal" />
      <g class="handle">
        <circle :cx="c(a.x)" :cy="c(a.y)" :r="cell * 0.3" />
        <text :x="c(a.x)" :y="c(a.y) + 4">A</text>
      </g>
      <g class="handle">
        <circle :cx="c(b.x)" :cy="c(b.y)" :r="cell * 0.3" />
        <text :x="c(b.x)" :y="c(b.y) + 4">B</text>
      </g>
    </svg>
    <div class="kwidget-controls">
      <label><input v-model="algorithm" type="radio" value="bresenham" /> Брезенхем</label>
      <label><input v-model="algorithm" type="radio" value="dda" /> DDA</label>
      <label><input v-model="algorithm" type="radio" value="compare" /> сравнить</label>
      <label><input v-model="showTable" type="checkbox" /> шаги Брезенхема</label>
      <button type="button" @click="swap">поменять A и B</button>
    </div>
    <div class="kwidget-controls">
      <span>A = ({{ a.x }}, {{ a.y }}), B = ({{ b.x }}, {{ b.y }})</span>
      <span>dx = {{ dx }}, dy = {{ dy }}</span>
      <span v-if="algorithm !== 'compare'">пикселей: {{ count }}</span>
      <span v-else>
        <i class="sw bres" /> только Брезенхем, <i class="sw dda" /> только DDA, отличий: {{ differ }}
      </span>
    </div>
    <table v-if="showTable" class="steps">
      <thead>
        <tr>
          <th>шаг</th>
          <th>x</th>
          <th>y</th>
          <th>error</th>
          <th>{{ bres.steep ? 'сдвигаем x?' : 'сдвигаем y?' }}</th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="(s, i) in bres.steps" :key="i">
          <td>{{ i }}</td>
          <td>{{ s.x }}</td>
          <td>{{ s.y }}</td>
          <td>{{ s.error }}</td>
          <td>{{ s.last ? '— конец' : s.move ? 'да (error > 0)' : 'нет' }}</td>
        </tr>
      </tbody>
    </table>
  </div>
</template>

<style scoped>
.line-raster svg {
  cursor: pointer;
}
.cell {
  fill: var(--vp-c-bg);
  stroke: var(--vp-c-divider);
  stroke-width: 1;
}
.cell.both {
  fill: var(--vp-c-text-1);
}
.cell.bres {
  fill: #3e7bd6;
}
.cell.dda {
  fill: #e0892b;
}
.center {
  fill: var(--vp-c-text-3);
  pointer-events: none;
}
.ideal {
  stroke: #e5484d;
  stroke-width: 2;
  pointer-events: none;
}
.handle circle {
  fill: #e5484d;
  stroke: var(--vp-c-bg);
  stroke-width: 2;
}
.handle text {
  fill: #fff;
  font: 600 12px var(--vp-font-family-base);
  text-anchor: middle;
  pointer-events: none;
}
.sw {
  display: inline-block;
  width: 0.9em;
  height: 0.9em;
  vertical-align: -0.1em;
  border-radius: 2px;
}
.sw.bres {
  background: #3e7bd6;
}
.sw.dda {
  background: #e0892b;
}
.steps {
  margin: 0.8em auto 0;
  font-family: var(--vp-font-family-mono);
  font-size: 13px;
}
.steps th,
.steps td {
  padding: 2px 10px;
  text-align: right;
}
</style>
