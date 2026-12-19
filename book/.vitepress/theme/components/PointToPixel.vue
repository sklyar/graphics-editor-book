<script setup lang="ts">
// Interactive figure for chapter 2: which pixel does a point with fractional coordinates fall into?
// The grid shows columns x = -2...7 and rows y = -1...4. Pixels with x < 0 or y < 0 are outside the
// image. The pointer position is converted with floor (rounded(.down)) and with truncation (Int(x)).
import { computed, ref } from 'vue'

const cell = 44
const minX = -2
const maxX = 7
const minY = -1
const maxY = 4
const margin = 28
const cols = maxX - minX + 1
const rows = maxY - minY + 1
const width = margin + cols * cell + 8
const height = margin + rows * cell + 8

// Point in image coordinates (units = pixels). The default shows the truncation trap.
const point = ref({ x: -0.35, y: 2.55 })

const toSvgX = (x: number) => margin + (x - minX) * cell
const toSvgY = (y: number) => margin + (y - minY) * cell

const floorCell = computed(() => ({ x: Math.floor(point.value.x), y: Math.floor(point.value.y) }))
const truncCell = computed(() => ({ x: Math.trunc(point.value.x), y: Math.trunc(point.value.y) }))
const inside = (c: { x: number; y: number }) => c.x >= 0 && c.y >= 0
const differs = computed(
  () => floorCell.value.x !== truncCell.value.x || floorCell.value.y !== truncCell.value.y,
)

const cells = computed(() => {
  const list: { x: number; y: number; outside: boolean }[] = []
  for (let y = minY; y <= maxY; y++) {
    for (let x = minX; x <= maxX; x++) list.push({ x, y, outside: x < 0 || y < 0 })
  }
  return list
})

const fmt = (v: number) => v.toFixed(2)

function move(e: PointerEvent) {
  const svg = e.currentTarget as SVGSVGElement
  const r = svg.getBoundingClientRect()
  const sx = ((e.clientX - r.left) / r.width) * width
  const sy = ((e.clientY - r.top) / r.height) * height
  const x = (sx - margin) / cell + minX
  const y = (sy - margin) / cell + minY
  if (x < minX || x >= maxX + 1 || y < minY || y >= maxY + 1) return
  point.value = { x, y }
}
</script>

<template>
  <div class="kwidget">
    <svg
      :viewBox="`0 0 ${width} ${height}`"
      :width="width"
      role="img"
      aria-label="Сетка пикселей; точка под курсором и пиксель, в который она попадает"
      @pointermove="move"
      @pointerdown="move"
    >
      <!-- Pixels -->
      <rect
        v-for="c in cells"
        :key="`${c.x},${c.y}`"
        :x="toSvgX(c.x)"
        :y="toSvgY(c.y)"
        :width="cell"
        :height="cell"
        :class="['px', { outside: c.outside }]"
      />
      <!-- Truncated cell (only when it differs from floor): a wrong answer -->
      <rect
        v-if="differs"
        :x="toSvgX(truncCell.x) + 2"
        :y="toSvgY(truncCell.y) + 2"
        :width="cell - 4"
        :height="cell - 4"
        class="trunc"
      />
      <!-- Floor cell: the right answer -->
      <rect
        :x="toSvgX(floorCell.x) + 1"
        :y="toSvgY(floorCell.y) + 1"
        :width="cell - 2"
        :height="cell - 2"
        class="floor"
      />
      <!-- Pixel centers -->
      <circle
        v-for="c in cells"
        :key="`c${c.x},${c.y}`"
        :cx="toSvgX(c.x + 0.5)"
        :cy="toSvgY(c.y + 0.5)"
        r="2"
        class="center"
      />
      <!-- Image border: x = 0 and y = 0 -->
      <line :x1="toSvgX(0)" :y1="toSvgY(minY)" :x2="toSvgX(0)" :y2="toSvgY(maxY + 1)" class="edge" />
      <line :x1="toSvgX(minX)" :y1="toSvgY(0)" :x2="toSvgX(maxX + 1)" :y2="toSvgY(0)" class="edge" />
      <!-- Axis labels -->
      <text
        v-for="x in cols"
        :key="`lx${x}`"
        :x="toSvgX(x - 1 + minX + 0.5)"
        :y="margin - 9"
        class="label"
        text-anchor="middle"
      >
        {{ x - 1 + minX }}
      </text>
      <text
        v-for="y in rows"
        :key="`ly${y}`"
        :x="margin - 8"
        :y="toSvgY(y - 1 + minY + 0.5) + 4"
        class="label"
        text-anchor="end"
      >
        {{ y - 1 + minY }}
      </text>
      <text :x="toSvgX(1) + 6" :y="toSvgY(minY) + 15" class="note">вне изображения (y &lt; 0)</text>
      <text :x="toSvgX(minX) + 4" :y="toSvgY(maxY + 1) - 6" class="note">x &lt; 0</text>
      <!-- The point -->
      <circle :cx="toSvgX(point.x)" :cy="toSvgY(point.y)" r="5" class="point" />
    </svg>
    <div class="kwidget-controls readout">
      <span>точка: (<b>{{ fmt(point.x) }}</b>, <b>{{ fmt(point.y) }}</b>)</span>
      <span class="ok">
        <code>rounded(.down)</code>: пиксель ({{ floorCell.x }}, {{ floorCell.y }})
        <template v-if="!inside(floorCell)"> — вне изображения, <code>plot</code> пропустит</template>
      </span>
      <span :class="differs ? 'bad' : ''">
        <code>Int(…)</code>: пиксель ({{ truncCell.x }}, {{ truncCell.y }})
        <template v-if="differs"> — неверно</template>
      </span>
    </div>
    <div class="kwidget-controls hint">Водите указателем по сетке. Точки — центры пикселей.</div>
  </div>
</template>

<style scoped>
.px {
  fill: var(--vp-c-bg);
  stroke: var(--vp-c-divider);
  stroke-width: 1;
}
.px.outside {
  fill: var(--vp-c-default-soft);
}
.floor {
  fill: none;
  stroke: var(--vp-c-brand-1);
  stroke-width: 3;
}
.trunc {
  fill: none;
  stroke: var(--vp-c-danger-1);
  stroke-width: 2;
  stroke-dasharray: 5 4;
}
.center {
  fill: var(--vp-c-text-3);
}
.edge {
  stroke: var(--vp-c-text-1);
  stroke-width: 2;
}
.point {
  fill: var(--vp-c-text-1);
  stroke: var(--vp-c-bg);
  stroke-width: 2;
  pointer-events: none;
}
.label {
  fill: var(--vp-c-text-2);
  font-size: 12px;
  font-family: var(--vp-font-family-mono);
}
.note {
  fill: var(--vp-c-text-3);
  font-size: 11px;
}
.readout {
  font-family: var(--vp-font-family-mono);
  font-size: 13px;
}
.readout .ok {
  color: var(--vp-c-brand-1);
}
.readout .bad {
  color: var(--vp-c-danger-1);
}
.hint {
  font-size: 13px;
}
</style>
