<script setup lang="ts">
// Chapter 9 figure: what the numbers in the channels mean.
// Top: a fine black/white checker of 2×2 SCREEN pixels (each canvas is sized in device pixels,
// so the checker is not resampled by the browser), next to a gray of code 0.735 and a gray of
// code 0.5. Cells of 2×2 survive mild resampling (scaled display modes) better than 1×1.
// Seen from a distance, the checker emits half the light of white: the code-0.735 patch matches
// it, the code-0.5 patch is clearly darker.
// Below: a red→green gradient mixed in sRGB codes and mixed in linear light.
// decode/encode mirror SRGB.swift of chapter 9 (code/ch09/KraskaEngine/Sources/RasterPlatform).
import { onBeforeUnmount, onMounted } from 'vue'

const decode = (c: number) => (c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4))
const encode = (l: number) => (l <= 0.0031308 ? l * 12.92 : 1.055 * Math.pow(l, 1 / 2.4) - 0.055)
const byte = (v: number) => Math.round(Math.min(Math.max(v, 0), 1) * 255)

const W = 540 // CSS pixels
const patchW = 170
const patchH = 90
const gradH = 40

type Paint = (x: number, y: number, w: number, h: number) => [number, number, number]

const patches: { label: string; paint: Paint }[] = [
  { label: 'шахматка: половина света', paint: (x, y) => ((((x >> 1) + (y >> 1)) & 1) === 0 ? [255, 255, 255] : [0, 0, 0]) },
  { label: 'код 0.735', paint: () => [byte(encode(0.5)), byte(encode(0.5)), byte(encode(0.5))] },
  { label: 'код 0.5', paint: () => [byte(0.5), byte(0.5), byte(0.5)] },
]
const gradients: { label: string; paint: Paint }[] = [
  {
    label: 'от красного к зелёному в кодах sRGB',
    paint: (x, _y, w) => {
      const t = (x + 0.5) / w
      return [byte(1 - t), byte(t), 0]
    },
  },
  {
    label: 'то же в линейном свете',
    paint: (x, _y, w) => {
      const t = (x + 0.5) / w
      return [byte(encode((1 - t) * decode(1))), byte(encode(t * decode(1))), 0]
    },
  },
]

// Canvases by index: function refs keep the order of the v-for, ref arrays do not promise it.
const patchCanvases: HTMLCanvasElement[] = []
const gradientCanvases: HTMLCanvasElement[] = []

function paintCanvas(el: HTMLCanvasElement, cssW: number, cssH: number, paint: Paint) {
  const dpr = window.devicePixelRatio || 1
  const w = Math.round(cssW * dpr)
  const h = Math.round(cssH * dpr)
  el.width = w
  el.height = h
  el.style.width = `${cssW}px`
  el.style.height = `${cssH}px`
  const ctx = el.getContext('2d')!
  const img = ctx.createImageData(w, h)
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const [r, g, b] = paint(x, y, w, h)
      const i = (y * w + x) * 4
      img.data[i] = r
      img.data[i + 1] = g
      img.data[i + 2] = b
      img.data[i + 3] = 255
    }
  }
  ctx.putImageData(img, 0, 0)
}

function draw() {
  patchCanvases.forEach((el, i) => paintCanvas(el, patchW, patchH, patches[i].paint))
  gradientCanvases.forEach((el, i) => paintCanvas(el, W, gradH, gradients[i].paint))
}

// Redraw when the page moves to a screen with another pixel ratio. The query names the current
// ratio, so after each change it is created again for the new one.
let mq: MediaQueryList | null = null
function watchRatio() {
  mq?.removeEventListener('change', onRatioChange)
  mq = window.matchMedia(`(resolution: ${window.devicePixelRatio}dppx)`)
  mq.addEventListener('change', onRatioChange)
}
function onRatioChange() {
  draw()
  watchRatio()
}
onMounted(() => {
  draw()
  watchRatio()
})
onBeforeUnmount(() => mq?.removeEventListener('change', onRatioChange))
</script>

<template>
  <div class="kwidget gamma-check">
    <div class="patches">
      <div v-for="(p, i) in patches" :key="p.label" class="patch">
        <div class="label">{{ p.label }}</div>
        <canvas :ref="(el) => { if (el) patchCanvases[i] = el as HTMLCanvasElement }" :width="patchW" :height="patchH" />
      </div>
    </div>
    <div v-for="(g, i) in gradients" :key="g.label" class="gradient">
      <div class="label">{{ g.label }}</div>
      <canvas :ref="(el) => { if (el) gradientCanvases[i] = el as HTMLCanvasElement }" :width="W" :height="gradH" />
    </div>
  </div>
</template>

<style scoped>
.gamma-check {
  width: fit-content;
  max-width: 100%;
  margin-left: auto;
  margin-right: auto;
  overflow-x: auto;
}
.patches {
  display: flex;
  gap: 15px;
}
.gradient {
  margin-top: 12px;
}
.label {
  margin-bottom: 4px;
  color: var(--vp-c-text-2);
  text-align: center;
}
canvas {
  display: block;
}
</style>
