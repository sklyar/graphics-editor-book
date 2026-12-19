<script setup lang="ts">
// One step of Bresenham's algorithm for a gentle line. The current pixel is (x, y). In the next
// column there are two candidates: (x+1, y) and (x+1, y+1). The ideal line crosses the center line
// of the next column at distance e below the center of row y. If e > 1/2, the line passes below
// the midpoint M between the candidate centers, and (x+1, y+1) is closer.
import { computed, ref } from 'vue'

const cell = 90
const pad = 30
const e = ref(0.3)

// Continuous coordinates of the figure: columns x and x+1, rows y-1 ... y+1 (y down).
// The current pixel center is at (0.5, 1.5) in figure cells.
const W = 3 * cell + 2 * pad
const H = 3 * cell + 2 * pad
const X = (u: number) => pad + u * cell
const Y = (v: number) => pad + v * cell

const choice = computed(() => (e.value > 0.5 ? 'down' : 'stay'))
// The ideal line goes through the current center (0.5, 1.5) with slope e per column.
const line = computed(() => ({ x1: X(0), y1: Y(1.5 - 0.5 * e.value), x2: X(2.9), y2: Y(1.5 + 2.4 * e.value) }))
const eText = computed(() => e.value.toFixed(2))
</script>

<template>
  <div class="kwidget midpoint">
    <svg :viewBox="`0 0 ${W} ${H}`" :width="W" :height="H">
      <defs>
        <clipPath id="midpoint-clip"><rect :x="X(0)" :y="Y(0)" :width="3 * cell" :height="3 * cell" /></clipPath>
      </defs>
      <!-- grid -->
      <g v-for="col in 3" :key="`c${col}`">
        <rect
          v-for="row in 3"
          :key="`r${row}`"
          :x="X(col - 1)"
          :y="Y(row - 1)"
          :width="cell"
          :height="cell"
          class="cell"
        />
      </g>
      <!-- current pixel -->
      <rect :x="X(0)" :y="Y(1)" :width="cell" :height="cell" class="current" />
      <!-- candidates -->
      <rect :x="X(1)" :y="Y(1)" :width="cell" :height="cell" :class="['cand', { chosen: choice === 'stay' }]" />
      <rect :x="X(1)" :y="Y(2)" :width="cell" :height="cell" :class="['cand', { chosen: choice === 'down' }]" />
      <!-- centers -->
      <circle :cx="X(0.5)" :cy="Y(1.5)" r="4" class="center-on" />
      <circle :cx="X(1.5)" :cy="Y(1.5)" r="4" class="center" />
      <circle :cx="X(1.5)" :cy="Y(2.5)" r="4" class="center" />
      <!-- midpoint -->
      <circle :cx="X(1.5)" :cy="Y(2)" r="6" class="mid" />
      <text :x="X(1.5) + 10" :y="Y(2) - 8" class="label mid-label">M</text>
      <!-- ideal line and e -->
      <line v-bind="line" class="ideal" clip-path="url(#midpoint-clip)" />
      <line :x1="X(1.5)" :y1="Y(1.5)" :x2="X(1.5)" :y2="Y(1.5 + e)" class="e" />
      <circle :cx="X(1.5)" :cy="Y(1.5 + e)" r="4" class="hit" />
      <text :x="X(1.5) - 12" :y="Y(1.5 + e / 2) + 5" class="label e-label">e</text>
      <!-- labels -->
      <text :x="X(0.5)" :y="Y(1) + 18" class="label small on-dark">(x, y)</text>
      <text :x="X(1.5)" :y="Y(1) + 18" class="label small">(x+1, y)</text>
      <text :x="X(1.5)" :y="Y(3) - 8" class="label small">(x+1, y+1)</text>
    </svg>
    <div class="kwidget-controls">
      <label>
        e = {{ eText }}
        <input v-model.number="e" type="range" min="0" max="1" step="0.01" />
      </label>
      <span v-if="choice === 'stay'">линия проходит выше середины M → остаёмся в строке y</span>
      <span v-else>линия проходит ниже середины M → переходим в строку y + 1</span>
    </div>
  </div>
</template>

<style scoped>
.cell {
  fill: var(--vp-c-bg);
  stroke: var(--vp-c-divider);
}
.current {
  fill: var(--vp-c-text-1);
  opacity: 0.85;
}
.cand {
  fill: transparent;
  stroke: var(--vp-c-text-3);
  stroke-width: 2;
  stroke-dasharray: 6 4;
}
.cand.chosen {
  fill: #3e7bd6;
  fill-opacity: 0.35;
  stroke: #3e7bd6;
  stroke-dasharray: none;
}
.center {
  fill: var(--vp-c-text-2);
}
.center-on {
  fill: var(--vp-c-bg);
}
.mid {
  fill: var(--vp-c-bg);
  stroke: #8e6cd8;
  stroke-width: 3;
}
.ideal {
  stroke: #e5484d;
  stroke-width: 2.5;
}
.e {
  stroke: #e0892b;
  stroke-width: 3;
}
.hit {
  fill: #e0892b;
}
.label {
  font: 13px var(--vp-font-family-base);
  fill: var(--vp-c-text-2);
  text-anchor: middle;
}
.label.small {
  font-size: 12px;
}
.label.on-dark {
  fill: var(--vp-c-bg);
}
.mid-label {
  fill: #8e6cd8;
  font-weight: 600;
  text-anchor: start;
}
.e-label {
  fill: #e0892b;
  font-weight: 600;
  font-style: italic;
}
</style>
