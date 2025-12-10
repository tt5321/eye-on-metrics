<template>
  <div class="app">
    <!-- Fixed Header -->
    <header class="header">
      <div class="header-content">
        <h1>
          <img src="/eye-on-metrics-logo.png" alt="logo" class="logo" />
          Eye-on-Metrics Dashboard
        </h1>
        <div class="tabs">
          <button
            :class="['tab', { active: mode === 'realtime' }]"
            @click="mode = 'realtime'"
          >
            Realtime Monitoring
          </button>
          <button
            :class="['tab', { active: mode === 'history' }]"
            @click="mode = 'history'"
          >
            History Query
          </button>
        </div>
      </div>
    </header>

    <!-- Main Content -->
    <main class="main-content">
      <!-- Realtime Mode -->
      <div v-if="mode === 'realtime'" class="realtime-layout">
        <!-- Left Sidebar -->
        <aside class="sidebar">
          <!-- Start/Stop Card -->
          <div class="card control-card">
            <button
              :class="['control-btn', isStreaming ? 'stop' : 'start']"
              :disabled="selectedHosts.length === 0"
              @click="toggleStreaming"
            >
              {{ isStreaming ? '⏹ Stop' : '▶ Start' }}
            </button>
            <div v-if="isStreaming" class="status">Updating...</div>
          </div>

          <!-- Select Hosts Card -->
          <div class="card host-card">
            <h3>Select Host(s)</h3>
            <div v-if="hosts.length > 0" class="host-list">
              <button
                v-for="host in hosts"
                :key="host"
                :class="['host-btn', { active: selectedHosts.includes(host) }]"
                :style="selectedHosts.includes(host) ? { backgroundColor: hostColors[host] } : {}"
                @click="toggleHost(host)"
              >
                {{ host }}
              </button>
            </div>
            <div v-else class="empty-state">
              no host available
            </div>
          </div>
        </aside>

        <!-- Right Content -->
        <div class="content">
          <!-- Charts -->
          <div class="charts-row">
            <div class="chart-card">
              <h3>CPU Usage (%)</h3>
              <MetricChart
                :data-map="cpuDataMap"
                :colors="hostColors"
              />
            </div>
            <div class="chart-card">
              <h3>Memory Usage (%)</h3>
              <MetricChart
                :data-map="memoryDataMap"
                :colors="hostColors"
              />
            </div>
          </div>

          <!-- Table -->
          <div class="table-card">
            <table v-if="selectedHosts.length > 0">
              <thead>
                <tr>
                  <th class="center">Host</th>
                  <th class="center">CPU</th>
                  <th class="center">Memory</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="host in selectedHosts" :key="host">
                  <td class="center host-cell">
                    <span class="color-dot" :style="{ backgroundColor: hostColors[host] }"></span>
                    {{ host }}
                  </td>
                  <td class="center">{{ getLatestValue(host, 'cpu') }}</td>
                  <td class="center">{{ getLatestValue(host, 'memory') }}</td>
                </tr>
              </tbody>
            </table>
            <div v-else class="empty-state">Select hosts to monitor</div>
          </div>
        </div>
      </div>

      <!-- History Mode -->
      <HistoryPanel
        v-if="mode === 'history'"
        :hosts="hosts"
      />
    </main>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, onUnmounted, watch } from 'vue'
import MetricChart from './components/MetricChart.vue'
import HistoryPanel from './components/HistoryPanel.vue'
import { fetchHosts, fetchMetrics } from './api/metrics.js'

const mode = ref('realtime')
const hosts = ref([])
const selectedHosts = ref([])
const isStreaming = ref(false)
const realtimeData = ref({})
let intervalId = null
let hostIntervalId = null
const maxPoints = 50

const colorPalette = ['#818cf8', '#6ee7b7', '#fcd34d', '#f9a8d4', '#93c5fd', '#a5b4fc', '#fca5a5', '#86efac']
const hostColors = ref({})

function assignColors(hostList) {
  hostList.forEach((host, index) => {
    if (!hostColors.value[host]) {
      hostColors.value[host] = colorPalette[index % colorPalette.length]
    }
  })
}

const cpuDataMap = computed(() => {
  const map = {}
  selectedHosts.value.forEach(host => {
    map[host] = realtimeData.value[host]?.cpu || []
  })
  return map
})

const memoryDataMap = computed(() => {
  const map = {}
  selectedHosts.value.forEach(host => {
    map[host] = realtimeData.value[host]?.memory || []
  })
  return map
})

function getLatestValue(host, type) {
  const data = realtimeData.value[host]?.[type]
  if (!data || data.length === 0) return '-'
  return data[data.length - 1].value.toFixed(1) + '%'
}

function toggleHost(host) {
  const index = selectedHosts.value.indexOf(host)
  if (index === -1) {
    selectedHosts.value.push(host)
  } else {
    selectedHosts.value.splice(index, 1)
  }
}

async function fetchAllMetrics() {
  for (const host of selectedHosts.value) {
    const data = await fetchMetrics(host)

    if (!realtimeData.value[host]) {
      realtimeData.value[host] = { cpu: [], memory: [] }
    }

    if (data.cpu && data.cpu.length > 0) {
      const latest = data.cpu[data.cpu.length - 1]
      realtimeData.value[host].cpu = [
        ...realtimeData.value[host].cpu.slice(-(maxPoints - 1)),
        latest
      ]
    }

    if (data.memory && data.memory.length > 0) {
      const latest = data.memory[data.memory.length - 1]
      realtimeData.value[host].memory = [
        ...realtimeData.value[host].memory.slice(-(maxPoints - 1)),
        latest
      ]
    }
  }
}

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

watch(selectedHosts, (newHosts) => {
  Object.keys(realtimeData.value).forEach(host => {
    if (!newHosts.includes(host)) {
      delete realtimeData.value[host]
    }
  })
}, { deep: true })

watch(hosts, (newHosts) => {
  assignColors(newHosts)
}, { deep: true })

onMounted(async () => {
  const hostList = await fetchHosts()
  hosts.value = hostList
  assignColors(hostList)

  hostIntervalId = setInterval(async () => {
    const hostList = await fetchHosts()
    hosts.value = hostList
    assignColors(hostList)
  }, 10000)
})

onUnmounted(() => {
  if (intervalId) {
    clearInterval(intervalId)
  }
  if (hostIntervalId) {
    clearInterval(hostIntervalId)
  }
})
</script>

<style>
* {
  box-sizing: border-box;
  margin: 0;
  padding: 0;
}

body {
  font-family: system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
  background: #f9fafb;
  min-height: 100vh;
}

.app {
  min-height: 100vh;
}

.header {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  background: white;
  border-bottom: 1px solid #e5e7eb;
  z-index: 100;
  padding: 12px 20px;
}

.header-content {
  max-width: 1800px;
  margin: 0 auto;
}

.header h1 {
  font-size: 28px;
  font-weight: 700;
  color: #111827;
  margin-bottom: 12px;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 10px;
}

.logo {
  width: 32px;
  height: 32px;
}

.tabs {
  display: flex;
  gap: 8px;
  justify-content: center;
}

.tab {
  padding: 8px 20px;
  border: none;
  border-radius: 6px;
  background: #f3f4f6;
  color: #374151;
  cursor: pointer;
  font-weight: 500;
  transition: all 0.2s;
}

.tab.active {
  background: #3b82f6;
  color: white;
}

.main-content {
  max-width: 1800px;
  margin: 0 auto;
  padding: 100px 20px 20px;
}

.realtime-layout {
  display: flex;
  gap: 20px;
}

.sidebar {
  width: 200px;
  flex-shrink: 0;
  display: flex;
  flex-direction: column;
  gap: 16px;
  height: fit-content;
  position: sticky;
  top: 100px;
}

.card {
  background: white;
  border-radius: 8px;
  padding: 16px;
  border: 1px solid #e5e7eb;
}

.control-btn {
  width: 100%;
  padding: 10px;
  border: none;
  border-radius: 6px;
  color: #ffffffff;
  cursor: pointer;
  font-weight: 500;
  font-size: 14px;
  transition: all 0.2s;
}

.control-btn.start {
  background: #119441d8;
}

.control-btn.stop {
  background: #ef4444;
}

.control-btn:disabled {
  background: #d1d5db;
  cursor: not-allowed;
}

.status {
  margin-top: 8px;
  font-size: 12px;
  color: #6f6e6eff;
  text-align: center;
}

.host-card h3 {
  font-size: 14px;
  color: #000000ff;
  letter-spacing: 0.5px;
  margin-bottom: 12px;
}

.host-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.host-btn {
  padding: 10px 12px;
  border: 1px solid #e5e7eb;
  border-radius: 6px;
  background: white;
  color: #000000ff;
  cursor: pointer;
  text-align: left;
  font-size: 14px;
  transition: all 0.2s;
}

.host-btn.active {
  border-color: transparent;
  color: #000000ff;
}

.content {
  flex: 1;
  min-width: 0;
}

.charts-row {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 16px;
  margin-bottom: 20px;
}

.chart-card {
  background: white;
  border-radius: 8px;
  padding: 16px;
  border: 1px solid #e5e7eb;
}

.chart-card h3 {
  font-size: 14px;
  color: #374151;
  margin-bottom: 12px;
}

.table-card {
  background: white;
  border-radius: 8px;
  padding: 16px;
  border: 1px solid #e5e7eb;
}

table {
  width: 100%;
  border-collapse: collapse;
}

thead tr {
  border-bottom: 1px solid #e5e7eb;
}

th {
  padding: 14px 16px;
  font-size: 10px;
  color: #374151;
}

th.left {
  text-align: left;
  width: 40%;
  font-weight: 500;
}

th.right {
  text-align: right;
  width: 30%;
  font-weight: 500;
}

th.center {
  text-align: center;
  width: 20%;
  font-weight: 500;
  font-size: 16px;
}

tbody tr {
  border-bottom: 1px solid #f3f4f6;
}

td {
  padding: 16px;
  color: #374151;
}

td.left {
  text-align: left;
  width: 40%;
}

td.right {
  text-align: right;
  width: 30%;
  font-weight: 600;
  font-size: 16px;
}

td.center {
  text-align: center;
  width: 20%;
  font-weight: 600;
  font-size: 16px;
}

.host-cell {
  display: flex;
  align-items: center;
  gap: 8px;
  min-width: 0;
}

.color-dot {
  width: 12px;
  height: 12px;
  border-radius: 50%;
  flex-shrink: 0;
}

.empty-state {
  text-align: center;
  color: #9ca3af;
  padding: 20px;
}
</style>