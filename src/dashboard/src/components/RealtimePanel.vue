<template>
  <div class="realtime-panel">
    <!-- Control Buttons -->
    <div class="controls">
      <button
        :class="['control-btn', isStreaming ? 'stop' : 'start']"
        :disabled="selectedHosts.length === 0"
        @click="toggleStreaming"
      >
        {{ isStreaming ? '⏹ Stop' : '▶ Start Monitoring' }}
      </button>
      <span v-if="isStreaming" class="status">● Updating...</span>
    </div>


    <!-- Realtime Metric Card -->
    <div v-if="selectedHosts.length > 0" class="metrics-cards">
      <div
        v-for="host in selectedHosts"
        :key="host"
        class="metric-card"
      >
        <div class="card-header">
          <span class="color-dot" :style="{ backgroundColor: colors[host] }"></span>
          <span class="host-name">{{ host }}</span>
        </div>
        <div class="card-values">
          <div class="value-item">
            <span class="label">CPU</span>
            <span class="value" :style="{ color: colors[host] }">
              {{ getLatestValue(host, 'cpu') }}
            </span>
          </div>
          <div class="value-item">
            <span class="label">Memory</span>
            <span class="value" :style="{ color: colors[host] }">
              {{ getLatestValue(host, 'memory') }}
            </span>
          </div>
        </div>
      </div>
    </div>

    <!-- CPU Chart -->
    <div v-if="selectedHosts.length > 0" class="chart-section">
      <MetricChart
        :data-map="cpuDataMap"
        :colors="colors"
        title="CPU Usage (%)"
      />
    </div>


    <!-- Memory Chart -->
    <div v-if="selectedHosts.length > 0" class="chart-section">
      <MetricChart
        :data-map="memoryDataMap"
        :colors="colors"
        title="Memory Usage (%)"
      />
    </div>

    <!-- Empty State -->
    <div v-if="selectedHosts.length === 0" class="empty-state">
      Please select host(s) to monitor
    </div>
  </div>
</template>

<script setup>
import { ref, computed, watch, onUnmounted } from 'vue'
import MetricChart from './MetricChart.vue'
import { fetchMetrics } from '../api/metrics.js'

const props = defineProps({
  selectedHosts: {
    type: Array,
    required: true
  },
  colors: {
    type: Object,
    default: () => ({})
  }
})

const isStreaming = ref(false)
const realtimeData = ref({})
let intervalId = null
const maxPoints = 50

// CPU data
const cpuDataMap = computed(() => {
  const map = {}
  props.selectedHosts.forEach(host => {
    map[host] = realtimeData.value[host]?.cpu || []
  })
  return map
})

// Memory data
const memoryDataMap = computed(() => {
  const map = {}
  props.selectedHosts.forEach(host => {
    map[host] = realtimeData.value[host]?.memory || []
  })
  return map
})

// Get the newest value
function getLatestValue(host, type) {
  const data = realtimeData.value[host]?.[type]
  if (!data || data.length === 0) return '-'
  return data[data.length - 1].value.toFixed(1) + '%'
}


// Fetch data
async function fetchAllMetrics() {
  for (const host of props.selectedHosts) {
    const data = await fetchMetrics(host)
    
    if (!realtimeData.value[host]) {
      realtimeData.value[host] = { cpu: [], memory: [] }
    }

    // Append new data and keep the most recent maxPoints
    if (data.cpu.length > 0) {
      const latest = data.cpu[data.cpu.length - 1]
      realtimeData.value[host].cpu = [
        ...realtimeData.value[host].cpu.slice(-(maxPoints - 1)),
        latest
      ]
    }

    if (data.memory.length > 0) {
      const latest = data.memory[data.memory.length - 1]
      realtimeData.value[host].memory = [
        ...realtimeData.value[host].memory.slice(-(maxPoints - 1)),
        latest
      ]
    }
  }
}

// Start/stop monitoring metrics
function toggleStreaming() {
  if (isStreaming.value) {
    clearInterval(intervalId)
    intervalId = null
  } else {
    fetchAllMetrics()
    intervalId = setInterval(fetchAllMetrics, 3000)
  }
  isStreaming.value = !isStreaming.value
}

// watch changes and clean up the data of the hosts that have been unselected
watch(() => props.selectedHosts, (newHosts) => {
  Object.keys(realtimeData.value).forEach(host => {
    if (!newHosts.includes(host)) {
      delete realtimeData.value[host]
    }
  })
}, { deep: true })

// Clean up when unloaded
onUnmounted(() => {
  if (intervalId) {
    clearInterval(intervalId)
  }
})
</script>

<style scoped>
.realtime-panel {
  background: white;
  border-radius: 8px;
  padding: 16px;
  box-shadow: 0 1px 3px rgba(0, 0, 0, 0.1);
}

.controls {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 16px;
}

.control-btn {
  padding: 10px 20px;
  border: none;
  border-radius: 6px;
  font-size: 14px;
  font-weight: 500;
  cursor: pointer;
  transition: all 0.2s;
}

.control-btn.start {
  background: #22c55e;
  color: white;
}

.control-btn.start:hover {
  background: #16a34a;
}

.control-btn.stop {
  background: #ef4444;
  color: white;
}

.control-btn.stop:hover {
  background: #dc2626;
}

.control-btn:disabled {
  background: #ccc;
  cursor: not-allowed;
}

.status {
  color: #22c55e;
  font-size: 14px;
}

.metrics-cards {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(200px, 1fr));
  gap: 12px;
  margin-bottom: 20px;
}

.metric-card {
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  padding: 12px;
}

.card-header {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-bottom: 10px;
}

.color-dot {
  width: 10px;
  height: 10px;
  border-radius: 50%;
}

.host-name {
  font-weight: 500;
  font-size: 14px;
}

.card-values {
  display: flex;
  gap: 20px;
}

.value-item {
  text-align: center;
}

.value-item .label {
  display: block;
  font-size: 12px;
  color: #666;
  margin-bottom: 4px;
}

.value-item .value {
  font-size: 20px;
  font-weight: bold;
  font-family: monospace;
}

.chart-section {
  margin-bottom: 20px;
}

.empty-state {
  text-align: center;
  color: #999;
  padding: 40px;
}
</style>