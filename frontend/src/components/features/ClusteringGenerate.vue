<template>
  <div>
    <div class="viz-container" ref="containerRef">
      <div class="viz-row" style="height:35%">
        <StreamsRoll
          ref="timeseriesStreamsRollRef"
          :streamValues="[generate.timeseries]"
          :maxSteps="maxSteps"
          :minValue="minValue"
          :maxValue="maxValue"
          :highlightIndices="highlightedIndices"
          :highlightWindowSize="highlightedWindowSize"
          :stepWidth="computedStepWidth"
          title="Generated TimeSeries"
          @scroll="onScroll"
        />
      </div>
      <div class="viz-row" style="height:35%">
        <StreamsRoll
          ref="complexityTransitionStreamsRollRef"
          :streamValues="curves.map(c => c.data)"
          :streamLabels="curves.map(c => c.label)"
          :maxSteps="maxSteps"
          :minValue="0"
          :maxValue="1"
          :valueResolution="0.01"
          :highlightIndices="highlightedIndices"
          :highlightWindowSize="highlightedWindowSize"
          :stepWidth="computedStepWidth"
          title="Targets / measured"
          @scroll="onScroll"
        />
      </div>
      <div class="viz-row" style="height:40%">
        <ClustersRoll
          ref="clustersRollRef"
          :compressedData="generate.compressedClusterSpans"
          :stepWidth="computedStepWidth"
          :maxSteps="maxSteps"
          @scroll="onScroll"
          @hover-cluster="onHoverCluster"
        />
      </div>
    </div>

    <ClusteringGenerateDialog
      v-model="openDialog"
      :on-file-selected="onFileSelected"
      :progress="progress"
      :job-id="props.jobId"
      @generated="handleGenerated"
    />
  </div>
</template>

<script setup lang="ts">
import StreamsRoll from '../visualizer/StreamsRoll.vue'
import ClustersRoll from '../visualizer/ClustersRoll.vue'
import { useScrollSync } from '../../composables/useScrollSync'
import { seriesBounds } from '../../composables/seriesBounds'
import { useRollViewportWidth } from '../../composables/useRollViewportWidth'

import { ref, nextTick, computed, onMounted, onUnmounted } from 'vue'
import ClusteringGenerateDialog from '../dialog/ClusteringGenerateDialog.vue'

const props = defineProps({ jobId: { type: String, required: false } })

type CompressedSpan = {
  window_min: number
  window_max: number
  cluster_ids: number[]
  indices: number[]
  fit_limits: number[]
  parent_index: number | null
}
type GenerationResult = {
  timeseries: number[]
  complexityTransition: number[]
  compressedClusterSpans: CompressedSpan[]
  loading: boolean
  mergeThresholdRatio: number
  surpriseTransition?: (number | null)[]
  profile?: { combined: (number | null)[]; surprise: (number | null)[] }
  processingTime: number | null
}
type GenerationResponse = {
  timeSeries: number[]
  complexityTransition?: number[]
  compressedClusterSpans?: CompressedSpan[]
  surpriseTransition?: (number | null)[]
  profile?: { combined: (number | null)[]; surprise: (number | null)[] }
  processingTime: number | null
}

const openDialog = ref(false)
const progress = ref({ percent: 0, status: 'idle' })

const generate = ref<GenerationResult>({
  timeseries: [],
  complexityTransition: [],
  compressedClusterSpans: [],
  loading: false,
  mergeThresholdRatio: 0.02,
  processingTime: null
})

const curves = computed(() => {
  const g = generate.value
  return [
    { label: 'C target', data: g.complexityTransition ?? [] },
    { label: 'C actual', data: g.profile?.combined ?? [] },
    { label: 'S target', data: g.surpriseTransition ?? [] },
    { label: 'S actual', data: g.profile?.surprise ?? [] }
  ].filter(row => row.data.some(v => v != null))
})

const onFileSelected = (event: Event) => {
  const file = (event.target as HTMLInputElement | null)?.files?.[0]
  if (!file) return
  const reader = new FileReader()
  reader.onload = (e) => {
    if (!e.target) return
    const text = e.target.result
    if (typeof text === 'string') {
      const json = JSON.parse(text)
      if (json.methodType === 'generate') {
        generate.value = json.generate
      }
    }
  }
  reader.readAsText(file)
}

const handleGenerated = (data: GenerationResponse) => {

  console.log('generated', data)
  // reactive updates
  generate.value.compressedClusterSpans = data.compressedClusterSpans || []

  if (!generate.value.timeseries) generate.value.timeseries = []
  generate.value.timeseries.splice(0, generate.value.timeseries.length, ...(data.timeSeries || []))
  generate.value.complexityTransition = data.complexityTransition || []

  generate.value.profile = data.profile
  generate.value.surpriseTransition = data.surpriseTransition
  generate.value.processingTime = data.processingTime

}

const saveToFile = () => {
  const data = { methodType: 'generate', generate: generate.value, downloadDatetime: new Date().toISOString() }
  const jsonStr = JSON.stringify(data, null, 2)
  const blob = new Blob([jsonStr], { type: 'application/json' })
  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url
  a.download = `time-series-generate-${data.downloadDatetime}.json`
  a.click()
  URL.revokeObjectURL(url)
}

// expose methods for header
const openParams = () => { openDialog.value = true }
const save = () => { saveToFile() }
import { defineExpose } from 'vue'
defineExpose({ openParams, saveToFile: save })

const containerRef = ref<HTMLElement | null>(null)
const rollViewportWidth = useRollViewportWidth(containerRef)
const timeseriesStreamsRollRef = ref(null)
const complexityTransitionStreamsRollRef = ref(null)
const clustersRollRef = ref(null)
const containerWidth = ref(containerRef.value ? containerRef.value.clientWidth : 0)
let resizeObserver: ResizeObserver | null = null
// スクロール同期
const { syncScroll } = useScrollSync([timeseriesStreamsRollRef, clustersRollRef, complexityTransitionStreamsRollRef])
const onScroll = (e: Event) => syncScroll(e)

// ハイライト状態
const highlightedIndices = ref<number[]>([])
const highlightedWindowSize = ref(0)

const onHoverCluster = (clusterInfo: { indices: number[]; windowSize: number } | null) => {
  if (clusterInfo) {
    highlightedIndices.value = clusterInfo.indices
    highlightedWindowSize.value = clusterInfo.windowSize
  } else {
    highlightedIndices.value = []
    highlightedWindowSize.value = 0
  }
}

// 最大ステップ数の計算
const maxSteps = computed(() => {
  if (!generate.value.timeseries) return 100
  return generate.value.timeseries.length
})

const valueBounds = computed(() => seriesBounds(generate.value.timeseries))
const minValue = computed(() => valueBounds.value.min)
const maxValue = computed(() => valueBounds.value.max)

// 左側の固定ラベルを除いたプロット領域に合わせてステップ幅を計算
const rollTitleWidth = 80
const plotAreaWidth = computed(() => Math.max(1, rollViewportWidth.value || containerWidth.value - rollTitleWidth))

const computedStepWidth = computed(() => {
  const widthPerStep = plotAreaWidth.value / Math.max(1, maxSteps.value)
  return Math.max(4, widthPerStep)
})

const updateWidth = () => {
  if (containerRef.value && containerRef.value.clientWidth > 0) containerWidth.value = containerRef.value.clientWidth
}

onMounted(() => {
  nextTick(updateWidth)
  if (containerRef.value) {
    resizeObserver = new ResizeObserver((entries) => {
      for (const entry of entries) {
        if (entry.contentRect.width > 0) containerWidth.value = entry.contentRect.width
      }
    })
    resizeObserver.observe(containerRef.value)
  }
})

onUnmounted(() => { if (resizeObserver) resizeObserver.disconnect() })
</script>

<style scoped>
.viz-container {
  display: flex;
  flex-direction: column;
  height: calc(100vh - 80px); /* adjust so it fills main area under header */
  width: 100%;
}
.viz-row {
  height: 50%;
  width: 100%;
  overflow-y: auto;
}
</style>
