<script setup lang="ts">
// Figure for chapter 5: how an image file becomes our Bitmap and back.
// Box colors show who does the work: Apple frameworks, RasterPlatform or Raster.
type Box = { label: string; sub: string; kind: 'apple' | 'platform' | 'raster' | 'file' }
const read: Box[] = [
  { label: 'Файл', sub: 'PNG, JPEG, HEIC…', kind: 'file' },
  { label: 'ImageIO', sub: 'CGImageSource', kind: 'apple' },
  { label: 'CGImage', sub: 'любой формат', kind: 'apple' },
  { label: 'CGContext', sub: 'sRGB, белый фон', kind: 'platform' },
  { label: 'Байты', sub: 'RGBA, 8 бит', kind: 'platform' },
  { label: 'Bitmap', sub: 'Float 0…1', kind: 'raster' },
]
const write: Box[] = [
  { label: 'Bitmap', sub: 'Float 0…1', kind: 'raster' },
  { label: 'rgba8()', sub: 'квантование', kind: 'raster' },
  { label: 'CGImage', sub: 'sRGB, 8 бит', kind: 'platform' },
  { label: 'ImageIO', sub: 'CGImageDestination', kind: 'apple' },
  { label: 'Файл', sub: 'PNG', kind: 'file' },
]
const W = 104
const GAP = 16
const x = (i: number) => 4 + i * (W + GAP)
</script>

<template>
  <figure class="ch05-pipe">
    <svg viewBox="0 0 724 250" width="724" role="img" aria-label="Путь изображения из файла в Bitmap и обратно">
      <defs>
        <marker id="ch05-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto">
          <path d="M 0 0 L 10 5 L 0 10 z" class="head" />
        </marker>
      </defs>
      <text x="4" y="16" class="row">Чтение: Bitmap(contentsOf:)</text>
      <g v-for="(b, i) in read" :key="'r' + i">
        <rect :x="x(i)" y="26" :width="W" height="54" rx="8" :class="['box', b.kind]" />
        <text :x="x(i) + W / 2" y="50" text-anchor="middle" class="label">{{ b.label }}</text>
        <text :x="x(i) + W / 2" y="68" text-anchor="middle" class="sub">{{ b.sub }}</text>
        <line v-if="i < read.length - 1" :x1="x(i) + W + 2" y1="53" :x2="x(i + 1) - 3" y2="53" class="link" marker-end="url(#ch05-arrow)" />
      </g>
      <text x="4" y="118" class="row">Запись: writePNG(to:)</text>
      <g v-for="(b, i) in write" :key="'w' + i">
        <rect :x="x(i)" y="128" :width="W" height="54" rx="8" :class="['box', b.kind]" />
        <text :x="x(i) + W / 2" y="152" text-anchor="middle" class="label">{{ b.label }}</text>
        <text :x="x(i) + W / 2" y="170" text-anchor="middle" class="sub">{{ b.sub }}</text>
        <line v-if="i < write.length - 1" :x1="x(i) + W + 2" y1="155" :x2="x(i + 1) - 3" y2="155" class="link" marker-end="url(#ch05-arrow)" />
      </g>
      <g transform="translate(4, 212)">
        <rect x="0" y="0" width="14" height="14" rx="3" class="box apple" />
        <text x="20" y="11" class="legend">фреймворки Apple</text>
        <rect x="150" y="0" width="14" height="14" rx="3" class="box platform" />
        <text x="170" y="11" class="legend">наш модуль RasterPlatform</text>
        <rect x="350" y="0" width="14" height="14" rx="3" class="box raster" />
        <text x="370" y="11" class="legend">наш движок Raster</text>
      </g>
    </svg>
    <figcaption>Рис. 5.2. Граница между файлами и нашим буфером. Разбирать форматы будет ImageIO, а приводить любую картинку к нашему формату — Core Graphics по нашему заказу.</figcaption>
  </figure>
</template>

<style scoped>
.ch05-pipe svg {
  color: var(--vp-c-text-1);
  font-family: var(--vp-font-family-base);
}
.box {
  stroke: var(--vp-c-divider);
  stroke-width: 1.5;
  fill: var(--vp-c-bg-soft);
}
.box.apple {
  fill: var(--vp-c-default-soft);
}
.box.platform {
  fill: var(--vp-c-brand-soft);
}
.box.raster {
  fill: var(--vp-c-tip-soft);
}
.label {
  fill: var(--vp-c-text-1);
  font-size: 14px;
  font-weight: 600;
}
.sub {
  fill: var(--vp-c-text-2);
  font-size: 11px;
}
.row,
.legend {
  fill: var(--vp-c-text-2);
  font-size: 12px;
}
.link {
  stroke: currentColor;
  stroke-width: 1.5;
}
.head {
  fill: currentColor;
}
</style>
