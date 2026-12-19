<script setup lang="ts">
// Chapter 5 widget: the round trip between bytes and our Float channels.
// The math repeats the Swift code: Float(b) / 255 and quantize() from Bytes.swift,
// with Float32 arithmetic emulated by Math.fround and Swift's rounded() (half away from zero).
import { computed, ref } from 'vue'

const f = Math.fround
const swiftRound = (x: number) => Math.sign(x) * Math.floor(Math.abs(x) + 0.5)
function quantize(value: number): number {
  const clamped = value > 0 ? Math.min(f(value), 1) : 0
  return swiftRound(f(clamped * 255))
}

const byte = ref(64)
const asFloat = computed(() => f(byte.value / 255))
const back = computed(() => quantize(asFloat.value))

const value = ref(0.42)
const toByte = computed(() => quantize(value.value))
const restored = computed(() => f(toByte.value / 255))
const error = computed(() => Math.abs(f(value.value) - restored.value))
const show = (x: number) => x.toPrecision(9)
</script>

<template>
  <div class="kwidget qrt">
    <div class="half">
      <p class="head">Байт → Float → байт</p>
      <label>байт <input v-model.number="byte" type="range" min="0" max="255" step="1" /> {{ byte }}</label>
      <p><code>Float({{ byte }}) / 255</code> = <code>{{ show(asFloat) }}</code></p>
      <p><code>quantize</code> → <code>{{ back }}</code> <span :class="back === byte ? 'ok' : 'bad'">{{ back === byte ? 'совпало' : 'не совпало' }}</span></p>
    </div>
    <div class="half">
      <p class="head">Float → байт → Float</p>
      <label>значение <input v-model.number="value" type="range" min="0" max="1" step="0.0001" /> {{ value.toFixed(4) }}</label>
      <p><code>quantize</code> → <code>{{ toByte }}</code> → <code>{{ show(restored) }}</code></p>
      <p>потеряли <code>{{ error.toFixed(6) }}</code> (половина шага: 1/510 ≈ 0.001961)</p>
    </div>
  </div>
</template>

<style scoped>
.qrt {
  display: flex;
  flex-wrap: wrap;
  gap: 1em 2em;
}
.half {
  flex: 1 1 280px;
}
.half p {
  margin: 0.4em 0;
}
.head {
  font-weight: 600;
}
label {
  display: flex;
  gap: 0.6em;
  align-items: center;
}
input[type='range'] {
  flex: 1;
}
.ok {
  color: var(--vp-c-green-1, #2e8b57);
}
.bad {
  color: var(--vp-c-danger-1);
}
</style>
