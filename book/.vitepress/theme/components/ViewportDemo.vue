<script setup lang="ts">
// Interactive figure for chapter 4: the viewport v = d·s + o. A 16×10 document (a Bresenham line
// inside a frame) is shown in a "view". Drag to pan, wheel or buttons to zoom around the pointer
// (buttons: around the view center). The readout shows the pointer in view and document
// coordinates; the document point under the pointer stays the same while zooming.
import { computed, ref } from 'vue'
import { bresenhamLine } from '../lib/lines.mjs'

const viewW = 560
const viewH = 300
const docW = 16
const docH = 10
const margin = 20

// Document pixels: a frame and a Bresenham line, like in chapter 3.
const ink = new Set<string>()
for (const [x, y] of bresenhamLine(2, 2, 13, 7)) ink.add(`${x},${y}`)
for (let x = 0; x < docW; x++) ink.add(`${x},0`), ink.add(`${x},${docH - 1}`)
for (let y = 0; y < docH; y++) ink.add(`0,${y}`), ink.add(`${docW - 1},${y}`)

function fitting() {
  const s = Math.min((viewW - 2 * margin) / docW, (viewH - 2 * margin) / docH)
  return { s, ox: (viewW - docW * s) / 2, oy: (viewH - docH * s) / 2 }
}
const fit = fitting()
const scale = ref(fit.s)
const offset = ref({ x: fit.ox, y: fit.oy })
// Pointer in view coordinates; the default sits on the line so the readout is meaningful.
const pointer = ref({ x: fit.ox + 8.3 * fit.s, y: fit.oy + 5.6 * fit.s })

const minScale = 4
const maxScale = 120

const toView = (d: { x: number; y: number }) => ({ x: d.x * scale.value + offset.value.x, y: d.y * scale.value + offset.value.y })
const toDoc = (v: { x: number; y: number }) => ({
  x: (v.x - offset.value.x) / scale.value,
  y: (v.y - offset.value.y) / scale.value,
})

function zoomTo(newScale: number, anchor: { x: number; y: number }) {
  const s = Math.min(Math.max(newScale, minScale), maxScale)
  const fixed = toDoc(anchor)
  scale.value = s
  offset.value = { x: anchor.x - fixed.x * s, y: anchor.y - fixed.y * s }
}

function svgPoint(e: MouseEvent | PointerEvent) {
  const svg = (e.currentTarget as Element).closest('svg') as SVGSVGElement
  const r = svg.getBoundingClientRect()
  return { x: ((e.clientX - r.left) / r.width) * viewW, y: ((e.clientY - r.top) / r.height) * viewH }
}

// Only one pointer drags at a time; a second finger is ignored.
let drag: { id: number; x: number; y: number } | null = null
function down(e: PointerEvent) {
  if (drag) return
  ;(e.currentTarget as Element).setPointerCapture(e.pointerId)
  const p = svgPoint(e)
  drag = { id: e.pointerId, ...p }
  pointer.value = p
}
function move(e: PointerEvent) {
  if (drag && e.pointerId !== drag.id) return
  const p = svgPoint(e)
  if (drag) {
    offset.value = { x: offset.value.x + p.x - drag.x, y: offset.value.y + p.y - drag.y }
    drag = { id: drag.id, ...p }
  }
  pointer.value = p
}
function up(e: PointerEvent) {
  if (drag && e.pointerId === drag.id) drag = null
}
function wheel(e: WheelEvent) {
  const p = svgPoint(e)
  pointer.value = p
  // deltaMode: 0 — пиксели, 1 — строки (колесо мыши в Firefox), 2 — страницы.
  const dy = e.deltaY * (e.deltaMode === 1 ? 16 : e.deltaMode === 2 ? 400 : 1)
  zoomTo(scale.value * Math.pow(1.002, -dy), p)
}
const center = { x: viewW / 2, y: viewH / 2 }
function reset() {
  scale.value = fit.s
  offset.value = { x: fit.ox, y: fit.oy }
}

const doc = computed(() => toDoc(pointer.value))
const pixel = computed(() => ({ x: Math.floor(doc.value.x), y: Math.floor(doc.value.y) }))
const insideDoc = computed(() => pixel.value.x >= 0 && pixel.value.x < docW && pixel.value.y >= 0 && pixel.value.y < docH)

const cells = computed(() => {
  const list: { x: number; y: number; on: boolean; v: { x: number; y: number } }[] = []
  for (let y = 0; y < docH; y++) for (let x = 0; x < docW; x++) list.push({ x, y, on: ink.has(`${x},${y}`), v: toView({ x, y }) })
  return list
})
const f = (v: number, digits = 2) => v.toFixed(digits)
</script>

<template>
  <div class="kwidget">
    <svg
      :viewBox="`0 0 ${viewW} ${viewH}`"
      :width="viewW"
      role="img"
      aria-label="Документ 16 на 10 пикселей внутри вида; перемещение и масштаб вокруг указателя"
      class="view"
      @pointerdown="down"
      @pointermove="move"
      @pointerup="up"
      @pointercancel="up"
      @wheel.prevent="wheel"
    >
      <clipPath id="vp-clip"><rect x="0" y="0" :width="viewW" :height="viewH" /></clipPath>
      <rect x="0" y="0" :width="viewW" :height="viewH" class="bg" />
      <g clip-path="url(#vp-clip)">
        <rect
          v-for="c in cells"
          :key="`${c.x},${c.y}`"
          :x="c.v.x"
          :y="c.v.y"
          :width="scale + 0.3"
          :height="scale + 0.3"
          :class="['px', { on: c.on }]"
        />
        <rect
          v-if="insideDoc"
          :x="toView(pixel).x"
          :y="toView(pixel).y"
          :width="scale"
          :height="scale"
          class="hit"
        />
        <!-- Document origin: d = (0, 0) lands at v = o -->
        <circle :cx="offset.x" :cy="offset.y" r="4" class="origin" />
        <text :x="offset.x + 6" :y="offset.y - 6" class="note">o</text>
      </g>
      <line :x1="pointer.x - 8" :y1="pointer.y" :x2="pointer.x + 8" :y2="pointer.y" class="cross" />
      <line :x1="pointer.x" :y1="pointer.y - 8" :x2="pointer.x" :y2="pointer.y + 8" class="cross" />
    </svg>
    <div class="kwidget-controls readout">
      <span>s = <b>{{ f(scale) }}</b></span>
      <span>o = (<b>{{ f(offset.x, 1) }}</b>, <b>{{ f(offset.y, 1) }}</b>)</span>
      <span>v = ({{ f(pointer.x, 1) }}, {{ f(pointer.y, 1) }})</span>
      <span>d = (v − o) / s = (<b>{{ f(doc.x) }}</b>, <b>{{ f(doc.y) }}</b>)</span>
      <span>пиксель: <template v-if="insideDoc">({{ pixel.x }}, {{ pixel.y }})</template><template v-else>вне документа</template></span>
    </div>
    <div class="kwidget-controls">
      <button @click="zoomTo(scale * 1.5, center)">Крупнее</button>
      <button @click="zoomTo(scale / 1.5, center)">Мельче</button>
      <button @click="reset">Вписать</button>
      <span class="hint">Тяните — сдвиг. Колесо или жест — масштаб вокруг указателя: число d под ним не меняется.</span>
    </div>
  </div>
</template>

<style scoped>
.view {
  cursor: grab;
  /* Vertical swipes still scroll the page; horizontal drags and pinch go to the figure. */
  touch-action: pan-y;
}
.bg {
  fill: var(--vp-c-default-soft);
}
.px {
  fill: #fff;
  stroke: rgba(128, 128, 128, 0.25);
  stroke-width: 0.5;
}
.px.on {
  fill: #222;
}
.hit {
  fill: none;
  stroke: var(--vp-c-brand-1);
  stroke-width: 2.5;
}
.origin {
  fill: var(--vp-c-danger-1);
}
.note {
  fill: var(--vp-c-danger-1);
  font-size: 13px;
  font-family: var(--vp-font-family-mono);
}
.cross {
  stroke: var(--vp-c-danger-1);
  stroke-width: 1.5;
  pointer-events: none;
}
.readout {
  font-family: var(--vp-font-family-mono);
  font-size: 13px;
}
.hint {
  font-size: 13px;
}
</style>
