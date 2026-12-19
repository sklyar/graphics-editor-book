<script setup lang="ts">
// Figure for chapter 1: what lives in the engine package and what lives in the app.
const boxes = [
  {
    x: 10,
    title: 'Пакет KraskaEngine',
    subtitle: 'модуль Raster',
    items: ['Color', 'Bitmap', 'quantize()', 'rgba8()'],
  },
  {
    x: 250,
    title: 'Приложение Kraska',
    subtitle: 'SwiftUI + Core Graphics',
    items: ['makeGradient()', 'makeCGImage()', 'ContentView', 'KraskaApp'],
  },
]
</script>

<template>
  <figure class="ch01-arch">
    <svg viewBox="0 0 600 200" width="600" role="img" aria-label="Архитектура после первой главы">
      <defs>
        <marker id="ch01-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto">
          <path d="M 0 0 L 10 5 L 0 10 z" class="head" />
        </marker>
      </defs>
      <g v-for="b in boxes" :key="b.title">
        <rect :x="b.x" y="10" width="200" height="180" rx="10" class="box" />
        <text :x="b.x + 100" y="36" text-anchor="middle" class="title">{{ b.title }}</text>
        <text :x="b.x + 100" y="54" text-anchor="middle" class="subtitle">{{ b.subtitle }}</text>
        <text v-for="(it, i) in b.items" :key="it" :x="b.x + 100" :y="88 + i * 26" text-anchor="middle" class="item">{{ it }}</text>
      </g>
      <rect x="490" y="70" width="100" height="60" rx="10" class="box screen" />
      <text x="540" y="105" text-anchor="middle" class="title">Экран</text>
      <line x1="212" y1="100" x2="246" y2="100" class="link" marker-end="url(#ch01-arrow)" />
      <text x="229" y="90" text-anchor="middle" class="note">байты</text>
      <line x1="452" y1="100" x2="486" y2="100" class="link" marker-end="url(#ch01-arrow)" />
      <text x="469" y="90" text-anchor="middle" class="note">CGImage</text>
    </svg>
    <figcaption>Рис. 1.3. Что где живёт после первой главы. Движок ничего не знает о macOS; приложение знает о движке.</figcaption>
  </figure>
</template>

<style scoped>
.ch01-arch svg {
  color: var(--vp-c-text-1);
  font-family: var(--vp-font-family-base);
}
.box {
  fill: var(--vp-c-bg-soft);
  stroke: var(--vp-c-divider);
  stroke-width: 1.5;
}
.screen {
  fill: var(--vp-c-default-soft);
}
.title {
  fill: var(--vp-c-text-1);
  font-size: 14px;
  font-weight: 600;
}
.subtitle {
  fill: var(--vp-c-text-2);
  font-size: 12px;
}
.item {
  fill: var(--vp-c-text-1);
  font-family: var(--vp-font-family-mono);
  font-size: 13px;
}
.note {
  fill: var(--vp-c-text-2);
  font-size: 10px;
}
.link {
  stroke: currentColor;
  stroke-width: 1.5;
}
.head {
  fill: currentColor;
}
</style>
