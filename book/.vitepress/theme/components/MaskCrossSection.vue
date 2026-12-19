<script setup lang="ts">
// Chapter 8 figure: a cross-section of the stroke mask for three accumulation rules.
// A long straight stroke of hard dabs (diameter 8, step d/16 = 0.5 px, as in Stroke) runs along
// x at y = 10.3. For pixel column x = 20 and rows 5…15 we accumulate the coverage of every dab
// (pixelCoverage from ../lib/brush.mjs, bit-exact with Swift) with a per-dab flow f:
//   over:   m = m + k·f·(1 − m)
//   max:    m = max(m, k·f)
//   toward: if k > m { m = m + (k − m)·f }   (Mask.stamp in chapter 8)
// and compare with the exact coverage of the band |y − 10.3| ≤ 4 in that pixel. As in Stroke,
// the slider's flow is paint per pass; the per-dab flow is f = 1 − (1 − flow)^(1/16).
import { pixelCoverage } from '../lib/brush.mjs'

const diameter = 8
const center = 10.3
const step = diameter / 16
const column = 20
const rows = Array.from({ length: 11 }, (_, i) => i + 5)

type Rule = 'exact' | 'over' | 'max' | 'toward'
const series: { key: Rule; name: string; color: string }[] = [
  { key: 'exact', name: 'точное покрытие', color: 'var(--mask-exact)' },
  { key: 'over', name: '«over»', color: '#f47230' },
  { key: 'max', name: 'max', color: '#257de0' },
  { key: 'toward', name: 'к покрытию', color: '#00b894' },
]

// Per-dab flow, as Stroke.init computes it: four square roots give the 16th root.
function perDab(flow: number) {
  let keep = 1 - flow
  for (let i = 0; i < 4; i++) keep = Math.sqrt(keep)
  return 1 - keep
}

function profile(flow: number) {
  const f = perDab(flow)
  return rows.map((y) => {
    let over = 0
    let max = 0
    let toward = 0
    for (let x = 0; x <= 40 + 1e-9; x += step) {
      const k = pixelCoverage(column, y, x, center, diameter, 1)
      over = over + k * f * (1 - over)
      max = Math.max(max, k * f)
      if (k > toward) toward = toward + (k - toward) * f
    }
    const exact = Math.max(0, Math.min(y + 1, center + diameter / 2) - Math.max(y, center - diameter / 2))
    return { y, exact, over, max, toward } as Record<Rule, number> & { y: number }
  })
}

const panels = [
  { flow: 1, title: 'поток 1', data: profile(1) },
  { flow: 0.3, title: 'поток 0.3 за проход (0.022 на отпечаток)', data: profile(0.3) },
]

// Geometry of one panel.
const W = 640
const H = 170
const left = 34
const right = 8
const top = 22
const bottom = 22
const plotW = W - left - right
const plotH = H - top - bottom
const groupW = plotW / rows.length
const barW = (groupW - 10) / series.length
const yOf = (v: number) => top + plotH * (1 - v)
</script>

<template>
  <div class="kwidget mask-xsec">
    <div class="legend">
      <span v-for="s in series" :key="s.key"><i :style="{ background: s.color }" /> {{ s.name }}</span>
    </div>
    <svg v-for="p in panels" :key="p.flow" :viewBox="`0 0 ${W} ${H}`" :width="W" :height="H" role="img" :aria-label="`Разрез маски мазка, ${p.title}`">
      <text :x="left" :y="14" class="title">{{ p.title }}</text>
      <g v-for="v in [0, 0.5, 1]" :key="v">
        <line :x1="left" :x2="W - right" :y1="yOf(v)" :y2="yOf(v)" class="grid" />
        <text :x="left - 6" :y="yOf(v) + 4" class="tick end">{{ v }}</text>
      </g>
      <g v-for="(row, i) in p.data" :key="row.y">
        <rect
          v-for="(s, j) in series"
          :key="s.key"
          :x="left + i * groupW + 5 + j * barW + 1"
          :y="yOf(row[s.key])"
          :width="barW - 2"
          :height="Math.max(plotH * row[s.key], 0)"
          :fill="s.color"
          rx="1.5"
        >
          <title>строка {{ row.y }}, {{ s.name }}: {{ row[s.key].toFixed(3) }}</title>
        </rect>
        <text :x="left + i * groupW + groupW / 2" :y="H - 6" class="tick">{{ row.y }}</text>
      </g>
    </svg>
  </div>
</template>

<style scoped>
.mask-xsec {
  --mask-exact: #8a8a8a;
}
.legend {
  display: flex;
  flex-wrap: wrap;
  gap: 4px 16px;
  justify-content: center;
  font-size: 13px;
  color: var(--vp-c-text-1);
}
.legend i {
  display: inline-block;
  width: 0.9em;
  height: 0.9em;
  vertical-align: -0.1em;
  border-radius: 2px;
}
.grid {
  stroke: var(--vp-c-divider);
  stroke-width: 1;
}
.tick {
  fill: var(--vp-c-text-2);
  font: 11px var(--vp-font-family-mono);
  text-anchor: middle;
}
.tick.end {
  text-anchor: end;
}
.title {
  fill: var(--vp-c-text-1);
  font: 600 12px var(--vp-font-family-base);
}
</style>
