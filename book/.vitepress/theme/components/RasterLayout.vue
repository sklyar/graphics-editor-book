<script setup lang="ts">
// Figure for chapter 1: a small image as a grid of pixels and the same pixels as one array,
// row after row. The selected pixel is highlighted in both views.
import { computed, ref } from 'vue'

const W = 6
const H = 4
const CELL = 44
const SLOT = 22
const GAP = 4 // extra space between rows in the array strip

const sel = ref({ x: 3, y: 2 })
const showBytes = ref(false)

// The same formulas as makeGradient() in chapter 1, in 32-bit floats like Swift's Float.
const f = Math.fround
function color(x: number, y: number) {
  const r = f(f(x) / f(W - 1))
  const g = f(f(y) / f(H - 1))
  return { r, g, b: f(0.25) }
}
// quantize() from Bytes.swift: clamp to 0...1, multiply by 255, round.
function quantize(v: number) {
  const c = Math.min(Math.max(v, 0), 1)
  return Math.round(f(c * 255))
}
function css(x: number, y: number) {
  const c = color(x, y)
  return `rgb(${quantize(c.r)}, ${quantize(c.g)}, ${quantize(c.b)})`
}

const gridW = W * CELL
const stripW = W * H * SLOT + (H - 1) * GAP
const svgW = Math.max(stripW, gridW) + 40
const gridX = (svgW - gridW) / 2
const gridY = 28
const stripX = (svgW - stripW) / 2
const stripY = gridY + H * CELL + 70
const svgH = stripY + SLOT + 44

function slotX(i: number) {
  return stripX + i * SLOT + Math.floor(i / W) * GAP
}

const index = computed(() => sel.value.y * W + sel.value.x)
const bytes = computed(() => {
  const c = color(sel.value.x, sel.value.y)
  return [quantize(c.r), quantize(c.g), quantize(c.b), quantize(1)]
})
const link = computed(() => {
  const x1 = gridX + sel.value.x * CELL + CELL / 2
  const y1 = gridY + (sel.value.y + 1) * CELL
  const x2 = slotX(index.value) + SLOT / 2
  const y2 = stripY
  const my = (y1 + y2) / 2
  return `M ${x1} ${y1} C ${x1} ${my}, ${x2} ${my}, ${x2} ${y2}`
})

function select(x: number, y: number) {
  sel.value = { x, y }
}
</script>

<template>
  <div class="kwidget raster-layout">
    <svg :viewBox="`0 0 ${svgW} ${svgH}`" :width="svgW" role="img" aria-label="Пиксели изображения и их место в массиве">
      <!-- column and row numbers -->
      <text v-for="x in W" :key="'cx' + x" class="label" :x="gridX + (x - 0.5) * CELL" :y="gridY - 8" text-anchor="middle">{{ x - 1 }}</text>
      <text v-for="y in H" :key="'ry' + y" class="label" :x="gridX - 10" :y="gridY + (y - 0.5) * CELL + 4" text-anchor="end">{{ y - 1 }}</text>
      <text class="axis" :x="gridX + gridW + 10" :y="gridY - 8">x</text>
      <text class="axis" :x="gridX - 10" :y="gridY + H * CELL + 18" text-anchor="end">y</text>

      <!-- the image -->
      <g v-for="y in H" :key="'row' + y">
        <rect
          v-for="x in W"
          :key="'c' + x"
          :x="gridX + (x - 1) * CELL"
          :y="gridY + (y - 1) * CELL"
          :width="CELL"
          :height="CELL"
          :fill="css(x - 1, y - 1)"
          class="cell"
          @mouseenter="select(x - 1, y - 1)"
          @click="select(x - 1, y - 1)"
        />
      </g>
      <rect class="sel" :x="gridX + sel.x * CELL + 1.5" :y="gridY + sel.y * CELL + 1.5" :width="CELL - 3" :height="CELL - 3" />

      <path class="link" :d="link" />

      <!-- the array -->
      <text class="label" :x="stripX" :y="stripY - 10">pixels</text>
      <g v-for="i in W * H" :key="'s' + i">
        <rect
          :x="slotX(i - 1)"
          :y="stripY"
          :width="SLOT"
          :height="SLOT"
          :fill="css((i - 1) % W, Math.floor((i - 1) / W))"
          class="cell"
          @mouseenter="select((i - 1) % W, Math.floor((i - 1) / W))"
          @click="select((i - 1) % W, Math.floor((i - 1) / W))"
        />
        <text class="index" :class="{ active: i - 1 === index }" :x="slotX(i - 1) + SLOT / 2" :y="stripY + SLOT + 13" text-anchor="middle">{{ i - 1 }}</text>
      </g>
      <rect class="sel" :x="slotX(index) + 1" :y="stripY + 1" :width="SLOT - 2" :height="SLOT - 2" />
      <text v-for="y in H" :key="'rl' + y" class="label small" :x="slotX((y - 1) * W) + (W * SLOT) / 2" :y="stripY + SLOT + 32" text-anchor="middle">строка {{ y - 1 }}</text>
    </svg>

    <div class="kwidget-controls">
      <span class="formula">
        пиксель ({{ sel.x }}, {{ sel.y }}) → индекс = {{ sel.y }} · {{ W }} + {{ sel.x }} = <b>{{ index }}</b>
      </span>
      <label><input v-model="showBytes" type="checkbox" /> показать байты</label>
    </div>
    <div v-if="showBytes" class="bytes">
      <span>байты {{ index * 4 }}…{{ index * 4 + 3 }} в <code>rgba8()</code>:</span>
      <span v-for="(b, k) in bytes" :key="k" class="byte"><i>{{ 'RGBA'[k] }}</i>{{ b }}</span>
    </div>
  </div>
</template>

<style scoped>
.raster-layout svg {
  color: var(--vp-c-text-1);
  font-family: var(--vp-font-family-mono);
}
.cell {
  stroke: var(--vp-c-bg);
  stroke-width: 1;
  cursor: pointer;
}
.sel {
  fill: none;
  stroke: currentColor;
  stroke-width: 3;
  pointer-events: none;
}
.link {
  fill: none;
  stroke: currentColor;
  stroke-width: 1.5;
  stroke-dasharray: 4 3;
  opacity: 0.6;
}
.label {
  fill: var(--vp-c-text-2);
  font-size: 12px;
}
.label.small {
  font-size: 10px;
}
.axis {
  fill: var(--vp-c-text-2);
  font-size: 13px;
  font-style: italic;
}
.index {
  fill: var(--vp-c-text-3);
  font-size: 9px;
}
.index.active {
  fill: var(--vp-c-text-1);
  font-weight: 700;
}
.formula {
  font-family: var(--vp-font-family-mono);
  color: var(--vp-c-text-1);
}
.bytes {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5em;
  align-items: center;
  margin-top: 0.6em;
  color: var(--vp-c-text-2);
}
.byte {
  padding: 0.1em 0.5em;
  border: 1px solid var(--vp-c-divider);
  border-radius: 4px;
  font-family: var(--vp-font-family-mono);
  color: var(--vp-c-text-1);
}
.byte i {
  margin-right: 0.3em;
  font-style: normal;
  color: var(--vp-c-text-3);
}
</style>
