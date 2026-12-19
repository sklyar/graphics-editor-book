<script setup lang="ts">
// Static figure: the same segment drawn as a 4-connected and as an 8-connected line.
import { bresenhamLine, fourConnectedLine } from '../lib/lines.mjs'

const cols = 12
const rows = 6
const cell = 22
const x0 = 0
const y0 = 0
const x1 = 11
const y1 = 5

const panels = [
  { title: '4-связная линия', pts: fourConnectedLine(x0, y0, x1, y1) },
  { title: '8-связная линия', pts: bresenhamLine(x0, y0, x1, y1) },
]
const filled = panels.map((p) => new Set(p.pts.map(([x, y]: number[]) => `${x},${y}`)))
const cells: { x: number; y: number }[] = []
for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) cells.push({ x, y })
const c = (v: number) => (v + 0.5) * cell
</script>

<template>
  <div class="connectivity">
    <div v-for="(p, i) in panels" :key="i" class="panel">
      <svg :viewBox="`0 0 ${cols * cell} ${rows * cell}`" :width="cols * cell" :height="rows * cell">
        <rect
          v-for="cl in cells"
          :key="`${cl.x},${cl.y}`"
          :x="cl.x * cell"
          :y="cl.y * cell"
          :width="cell"
          :height="cell"
          :class="['cell', { on: filled[i].has(`${cl.x},${cl.y}`) }]"
        />
        <line :x1="c(x0)" :y1="c(y0)" :x2="c(x1)" :y2="c(y1)" class="ideal" />
      </svg>
      <div class="caption">{{ p.title }}: {{ p.pts.length }} пикселей</div>
    </div>
  </div>
</template>

<style scoped>
.connectivity {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 1.5em;
  margin: 1.6em 0 0.4em;
  font-family: var(--vp-font-family-base);
}
.panel svg {
  display: block;
  max-width: 100%;
}
.caption {
  margin-top: 0.4em;
  text-align: center;
  font-size: 14px;
  color: var(--vp-c-text-2);
}
.cell {
  fill: var(--vp-c-bg);
  stroke: var(--vp-c-divider);
}
.cell.on {
  fill: var(--vp-c-text-1);
}
.ideal {
  stroke: #e5484d;
  stroke-width: 2;
}
</style>
