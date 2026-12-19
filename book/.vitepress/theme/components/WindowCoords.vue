<script setup lang="ts">
// Static figure for chapter 2: the same point in window coordinates (origin bottom-left, y up)
// and in the coordinates of a flipped view (origin top-left, y down).
// Window: 220 × 160. View inside the window: origin (20, 20) in window coordinates, size 180 × 110.
// Point P: (70, 60) in the window → (70 − 20, 110 − (60 − 20)) = (50, 70) in the flipped view.
const win = { x: 30, y: 30, w: 220, h: 160 }
const view = { wx: 20, wy: 20, w: 180, h: 110 }
const p = { wx: 70, wy: 60 }
// Window coordinates → SVG (y down).
const wsx = (x: number) => win.x + x
const wsy = (y: number) => win.y + win.h - y
// Right panel: the view alone, its top-left corner here.
const right = { x: 400, y: 60 }
const pv = { x: p.wx - view.wx, y: view.h - (p.wy - view.wy) }
</script>

<template>
  <figure class="kwidget wincoords">
    <svg viewBox="0 0 600 235" width="600" role="img" aria-label="Координаты окна и координаты перевёрнутого вида">
      <defs>
        <marker id="wc-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">
          <path d="M0,0 L10,5 L0,10 z" class="head" />
        </marker>
      </defs>

      <!-- Left: the window -->
      <text :x="win.x" :y="win.y - 12" class="title">Окно (AppKit)</text>
      <rect :x="win.x" :y="win.y" :width="win.w" :height="win.h" class="frame" />
      <rect
        :x="wsx(view.wx)"
        :y="wsy(view.wy + view.h)"
        :width="view.w"
        :height="view.h"
        class="view"
      />
      <text :x="wsx(view.wx) + 6" :y="wsy(view.wy + view.h) + 15" class="small">наш вид</text>
      <!-- Window axes from the bottom-left corner -->
      <line :x1="wsx(0)" :y1="wsy(0)" :x2="wsx(60)" :y2="wsy(0)" class="axis" marker-end="url(#wc-arrow)" />
      <line :x1="wsx(0)" :y1="wsy(0)" :x2="wsx(0)" :y2="wsy(60)" class="axis" marker-end="url(#wc-arrow)" />
      <text :x="wsx(64)" :y="wsy(0) + 4" class="axis-label">x</text>
      <text :x="wsx(0) - 4" :y="wsy(66)" class="axis-label" text-anchor="end">y</text>
      <text :x="wsx(0) - 4" :y="wsy(0) + 16" class="small" text-anchor="middle">(0, 0)</text>
      <circle :cx="wsx(p.wx)" :cy="wsy(p.wy)" r="4.5" class="point" />
      <text :x="wsx(p.wx) + 8" :y="wsy(p.wy) + 4" class="coord">P = (70, 60)</text>

      <!-- Middle: conversion -->
      <line x1="262" y1="135" x2="372" y2="135" class="axis" marker-end="url(#wc-arrow)" />
      <text x="317" y="125" class="code" text-anchor="middle">convert(_:from: nil)</text>

      <!-- Right: the flipped view -->
      <text :x="right.x" :y="right.y - 28" class="title">Наш вид (isFlipped)</text>
      <rect :x="right.x" :y="right.y" :width="view.w" :height="view.h" class="view solid" />
      <line :x1="right.x" :y1="right.y" :x2="right.x + 60" :y2="right.y" class="axis" marker-end="url(#wc-arrow)" />
      <line :x1="right.x" :y1="right.y" :x2="right.x" :y2="right.y + 60" class="axis" marker-end="url(#wc-arrow)" />
      <text :x="right.x + 64" :y="right.y + 4" class="axis-label">x</text>
      <text :x="right.x - 4" :y="right.y + 72" class="axis-label" text-anchor="end">y</text>
      <text :x="right.x" :y="right.y - 8" class="small" text-anchor="middle">(0, 0)</text>
      <circle :cx="right.x + pv.x" :cy="right.y + pv.y" r="4.5" class="point" />
      <text :x="right.x + pv.x + 8" :y="right.y + pv.y + 4" class="coord">P = (50, 70)</text>
      <text :x="right.x" :y="right.y + view.h + 22" class="small">180 × 110, ось y вниз</text>
    </svg>
    <figcaption>
      Рис. 2.2. Одна и та же точка P в двух системах координат. Вид лежит в окне со сдвигом (20, 20),
      поэтому <code>convert</code> вычитает сдвиг и переворачивает ось y: x = 70 − 20 = 50,
      y = 110 − (60 − 20) = 70.
    </figcaption>
  </figure>
</template>

<style scoped>
.wincoords {
  text-align: center;
}
.frame {
  fill: var(--vp-c-bg-soft);
  stroke: var(--vp-c-text-2);
  stroke-width: 1.5;
}
.view {
  fill: none;
  stroke: var(--vp-c-brand-1);
  stroke-width: 1.5;
  stroke-dasharray: 6 4;
}
.view.solid {
  fill: var(--vp-c-bg-soft);
  stroke-dasharray: none;
}
.axis {
  stroke: var(--vp-c-text-1);
  stroke-width: 1.5;
}
.head {
  fill: var(--vp-c-text-1);
}
.point {
  fill: var(--vp-c-danger-1);
}
.title {
  fill: var(--vp-c-text-1);
  font-size: 14px;
  font-weight: 600;
  font-family: var(--vp-font-family-base);
}
.axis-label {
  fill: var(--vp-c-text-1);
  font-size: 13px;
  font-style: italic;
  font-family: var(--vp-font-family-base);
}
.small {
  fill: var(--vp-c-text-2);
  font-size: 11.5px;
  font-family: var(--vp-font-family-base);
}
.coord {
  fill: var(--vp-c-text-1);
  font-size: 12.5px;
  font-family: var(--vp-font-family-mono);
}
.code {
  fill: var(--vp-c-text-2);
  font-size: 11px;
  font-family: var(--vp-font-family-mono);
}
figcaption {
  text-align: left;
}
</style>
