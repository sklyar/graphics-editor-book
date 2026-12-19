<script setup lang="ts">
// Interactive figure for chapter 4: one row of document pixels shown at zoom z (screen pixels per
// document pixel) with offset o (in screen pixels). Each screen pixel takes the color of the
// document pixel under its center (nearest-neighbor sampling). With a fractional zoom the
// document pixels get uneven widths; with a fractional offset a pixel border falls inside a
// screen pixel.
import { computed, ref } from 'vue'

const docColors = ['#e4572e', '#29335c', '#f3a712', '#669bbc', '#a8c686', '#6a4c93', '#e4572e', '#29335c']
const screenCount = 28
const cell = 20
const width = screenCount * cell + 2
const zoom = ref(2.5)
const offset = ref(0.5)

// Document pixel shown by each screen pixel: the one under the screen pixel's center.
const screen = computed(() =>
  Array.from({ length: screenCount }, (_, i) => {
    const d = Math.floor((i + 0.5 - offset.value) / zoom.value)
    return d >= 0 && d < docColors.length ? d : -1
  }),
)
// Width of each document pixel in whole screen pixels.
const widths = computed(() =>
  docColors.map((_, d) => screen.value.filter((s) => s === d).length).filter((w, d) => (d + 1) * zoom.value + offset.value <= screenCount),
)
</script>

<template>
  <div class="kwidget">
    <svg :viewBox="`0 0 ${width} 118`" :width="width" role="img" aria-label="Пиксели документа и пиксели экрана при выборке ближайшего соседа">
      <text x="1" y="12" class="label">пиксели документа (сдвинуты на o и растянуты в z раз)</text>
      <rect
        v-for="(c, d) in docColors"
        :key="`d${d}`"
        :x="1 + (offset + d * zoom) * cell"
        y="18"
        :width="zoom * cell"
        height="26"
        :fill="c"
        class="doc"
      />
      <g v-for="(d, i) in screen" :key="`s${i}`">
        <rect :x="1 + i * cell" y="70" :width="cell" height="26" :fill="d >= 0 ? docColors[d] : 'transparent'" class="screen" />
        <circle :cx="1 + (i + 0.5) * cell" cy="58" r="1.6" class="center" />
      </g>
      <text x="1" y="112" class="label">пиксели экрана: цвет берётся из-под центра (точки)</text>
    </svg>
    <div class="kwidget-controls">
      <label>z = <b>{{ zoom.toFixed(2) }}</b> <input v-model.number="zoom" type="range" min="1" max="4" step="0.25" /></label>
      <label>o = <b>{{ offset.toFixed(2) }}</b> <input v-model.number="offset" type="range" min="0" max="1" step="0.25" /></label>
      <span>ширины в пикселях экрана: <b>{{ widths.join(', ') }}</b></span>
    </div>
  </div>
</template>

<style scoped>
.doc {
  stroke: var(--vp-c-bg);
  stroke-width: 1;
}
.screen {
  stroke: var(--vp-c-divider);
  stroke-width: 1;
}
.center {
  fill: var(--vp-c-text-3);
}
.label {
  fill: var(--vp-c-text-2);
  font-size: 11px;
}
input {
  vertical-align: middle;
}
</style>
