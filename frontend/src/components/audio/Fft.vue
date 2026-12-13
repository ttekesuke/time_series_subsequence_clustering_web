<template>
  <div class="fft-canvas-wrapper" :style="{ width: width + 'px' }">
    <canvas ref="canvas" :width="width" :height="height" />
  </div>
</template>

<script setup lang="ts">
import { onMounted, onBeforeUnmount, watch, ref, type PropType } from 'vue'

// Props
const props = defineProps({
  audioEl: {
    type: Object as PropType<HTMLAudioElement | null>,
    required: false, // audioElが後で生成されるケースに対応
    default: null,
  },
  width: {
    type: Number,
    default: 1920,
  },
  height: {
    type: Number,
    default: 400,
  },
  fftSize: {
    type: Number,
    default: 4096,
  },
  smoothingTimeConstant: {
    type: Number,
    default: 0.3,
  },
})

const canvas = ref<HTMLCanvasElement | null>(null)
let audioCtx: AudioContext | null = null
let source: MediaElementAudioSourceNode | null = null
let analyser: AnalyserNode | null = null
let dataArray: Uint8Array<ArrayBuffer> | null = null
let rafId: number | null = null
const sources = new WeakMap<HTMLAudioElement, MediaElementAudioSourceNode>()

function setupAudio(element: HTMLAudioElement) {

  if (!audioCtx) {
    const AudioContextClass = window.AudioContext || (window as Window & { webkitAudioContext?: typeof AudioContext }).webkitAudioContext
    if (!AudioContextClass) return
    audioCtx = new AudioContextClass()
  }

  try {
    source = sources.get(element) ?? audioCtx.createMediaElementSource(element)
    sources.set(element, source)
  } catch (err) {
    console.error('Failed to create MediaElementSource: ', err)
    return
  }

  analyser = audioCtx.createAnalyser()
  analyser.fftSize = props.fftSize
  analyser.smoothingTimeConstant = props.smoothingTimeConstant

  const bufferLength = analyser.frequencyBinCount
  dataArray = new Uint8Array(bufferLength)

  source.connect(analyser)
  analyser.connect(audioCtx.destination)
}

function teardownAudio() {
  stopDrawing()
  try {
    source?.disconnect()
    analyser?.disconnect()
  } catch (e) {}
  source = null
  analyser = null
  dataArray = null
}

function draw() {
  if (!canvas.value) return
  const c = canvas.value
  const ctx = c.getContext('2d')
  if (!ctx) return
  const w = props.width
  const h = props.height
  const marginLeft = 70
  const marginBottom = 70
  const marginTop = 10
  const plotW = w - marginLeft - 10
  const plotH = h - marginTop - marginBottom

  ctx.fillStyle = '#ffffff'
  ctx.fillRect(0, 0, w, h)


  // 軸
  ctx.strokeStyle = '#000000'
  ctx.lineWidth = 1
  ctx.beginPath()
  ctx.moveTo(marginLeft, marginTop)
  ctx.lineTo(marginLeft, marginTop + plotH)
  ctx.stroke()
  ctx.beginPath()
  ctx.moveTo(marginLeft, marginTop + plotH)
  ctx.lineTo(marginLeft + plotW, marginTop + plotH)
  ctx.stroke()

  // ラベル
  ctx.fillStyle = '#000000'
  ctx.font = '12px monospace'
  ctx.textAlign = 'center'
  ctx.fillText('Frequency (Hz)', marginLeft + plotW / 2, h - 20)
  ctx.save()
  ctx.translate(18, marginTop + plotH / 2)
  ctx.rotate(-Math.PI / 2)
  ctx.textAlign = 'center'
  ctx.fillText('Magnitude (%)', 0, 0)
  ctx.restore()

  if (!analyser || !dataArray) {
    ctx.font = '16px monospace'
    ctx.textAlign = 'center'
    ctx.fillText('No audio connected', marginLeft + plotW / 2, marginTop + plotH / 2)
    return
  }

  analyser.getByteFrequencyData(dataArray)

  const bins = dataArray.length
  const sampleRate = audioCtx?.sampleRate || 44100
  const nyquist = sampleRate / 2

  // 半音刻みで周波数リストを生成（例: 20Hz〜Nyquist）
  const semitoneFreqs = []
  let f = 20
  while (f < nyquist) {
    semitoneFreqs.push(f)
    f *= Math.pow(2, 1 / 12) // 半音ごとに周波数を増やす
  }

  // 周波数→x座標（logスケール）
  const logMin = Math.log10(20)
  const logMax = Math.log10(nyquist)
  function freqToX(freq: number) {
    return marginLeft + (Math.log10(freq) - logMin) / (logMax - logMin) * plotW
  }

  // 各半音の強度を計算してバー描画
  const barW = plotW / semitoneFreqs.length
  for (let i = 0; i < semitoneFreqs.length; i++) {
    const freq = semitoneFreqs[i]
    if (freq === undefined) continue
    const binIndex = Math.round((freq / nyquist) * (bins - 1))
    const value = dataArray[binIndex] ?? 0
    const magnitude = value / 255 // 0〜1 に正規化

    const barH = magnitude * plotH
    const x = freqToX(freq) - barW / 2
    const y = marginTop + (plotH - barH)
    const intensity = 255 - Math.floor(magnitude * 200)
    ctx.fillStyle = `rgb(${intensity}, ${intensity}, ${intensity})`
    ctx.fillRect(x, y, barW, barH)
  }

  // x軸 log目盛り
  ctx.fillStyle = '#000000'
  ctx.font = '12px monospace'
  ctx.textAlign = 'center'
  const freqs = [20, 50, 100, 200, 400, 800, 1600, 3200, 6400, 12800, nyquist]
  for (const f of freqs) {
    const x = freqToX(f)
    const y = marginTop + plotH + 16
    ctx.fillText(f + ' Hz', x, y)
    ctx.beginPath()
    ctx.moveTo(x, marginTop + plotH)
    ctx.lineTo(x, marginTop + plotH - 6)
    ctx.stroke()
  }

  // y軸目盛り (%)
  ctx.textAlign = 'right'
  const yTicks = [0, 0.25, 0.5, 0.75, 1.0]
  for (const t of yTicks) {
    const y = marginTop + plotH - t * plotH
    ctx.fillText(Math.round(t * 100) + '%', marginLeft - 8, y + 4)
    ctx.beginPath()
    ctx.moveTo(marginLeft, y)
    ctx.lineTo(marginLeft + 6, y)
    ctx.stroke()
  }

  rafId = requestAnimationFrame(draw)
}

function stopDrawing() {
  if (rafId !== null) cancelAnimationFrame(rafId)
  rafId = null
}

function handlePlayEvent() {
  if (!audioCtx || !analyser) return
  if (audioCtx.state === 'suspended') {
    audioCtx.resume().catch(err => console.warn('AudioContext resume failed:', err))
  }
  if (rafId === null) draw()
}

let attached: HTMLAudioElement | null = null

function attach(element: HTMLAudioElement | null) {
  attached?.removeEventListener('play', handlePlayEvent)
  attached?.removeEventListener('pause', stopDrawing)
  attached?.removeEventListener('ended', stopDrawing)
  teardownAudio()
  attached = element
  if (!element) {
    draw()
    return
  }
  setupAudio(element)
  element.addEventListener('play', handlePlayEvent)
  element.addEventListener('pause', stopDrawing)
  element.addEventListener('ended', stopDrawing)
  if (!element.paused) handlePlayEvent()
}

onMounted(() => attach(props.audioEl))
watch(() => props.audioEl, attach)

onBeforeUnmount(() => {
  attach(null)
  audioCtx?.close().catch(err => console.warn('AudioContext close failed:', err))
  audioCtx = null
})
</script>

<style scoped>
canvas {
  display: block;
}
</style>
