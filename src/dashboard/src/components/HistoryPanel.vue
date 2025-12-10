<template>
  <div class="history-panel">
    <!-- Query Form -->
    <div class="query-card">
      <div class="form-row">
        <div class="form-group">
          <label>Host</label>
          <select v-model="selectedHost">
            <option value="">Select a host</option>
            <option v-for="host in hosts" :key="host" :value="host">
              {{ host }}
            </option>
          </select>
        </div>

        <div class="form-group">
          <label>Start Time</label>
          <input type="datetime-local" v-model="startTime" />
        </div>

        <div class="form-group">
          <label>End Time</label>
          <input type="datetime-local" v-model="endTime" />
        </div>

        <div class="form-group">
          <label>&nbsp;</label>
          <button class="query-btn" @click="queryHistory" :disabled="isLoading">
            {{ isLoading ? 'Loading...' : 'Query' }}
          </button>
        </div>
      </div>

      <div class="metric-types">
        <span>Metrics:</span>
        <label class="checkbox-label">
          <input type="checkbox" v-model="metricTypes" value="cpu" />
          CPU
        </label>
        <label class="checkbox-label">
          <input type="checkbox" v-model="metricTypes" value="memory" />
          Memory
        </label>
      </div>
    </div>

    <!-- Error Message -->
    <div v-if="errorMsg" class="error-msg">
      {{ errorMsg }}
    </div>

    <!-- Results -->
    <div v-if="historyData" class="results">
      <div class="results-header">
        <h3>{{ historyData.host }} History</h3>
        <span class="record-count">
          (CPU: {{ historyData.cpu.length }} records, Memory: {{ historyData.memory.length }} records)
        </span>
      </div>

      <div class="charts-row">
        <!-- CPU Chart -->
        <div v-if="metricTypes.includes('cpu') && historyData.cpu.length > 0" class="chart-card">
          <h4>CPU Usage (%)</h4>
          <MetricChart
            :data-map="{ [historyData.host]: historyData.cpu }"
            :colors="{ [historyData.host]: '#818cf8' }"
          />
        </div>

        <!-- Memory Chart -->
        <div v-if="metricTypes.includes('memory') && historyData.memory.length > 0" class="chart-card">
          <h4>Memory Usage (%)</h4>
          <MetricChart
            :data-map="{ [historyData.host]: historyData.memory }"
            :colors="{ [historyData.host]: '#6ee7b7' }"
          />
        </div>
      </div>
    </div>

    <!-- Empty State -->
    <div v-if="!historyData && !errorMsg" class="empty-state">
      Select a host and time range to query history
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import MetricChart from './MetricChart.vue'
import { fetchHistory } from '../api/metrics.js'

const props = defineProps({
  hosts: {
    type: Array,
    required: true
  }
})

const selectedHost = ref('')
const startTime = ref('')
const endTime = ref('')
const metricTypes = ref(['cpu', 'memory'])
const historyData = ref(null)
const isLoading = ref(false)
const errorMsg = ref('')

async function queryHistory() {
  errorMsg.value = ''
  
  if (!selectedHost.value) {
    errorMsg.value = 'Please select a host'
    return
  }
  
  if (!startTime.value || !endTime.value) {
    errorMsg.value = 'Please select start and end time'
    return
  }

  if (metricTypes.value.length === 0) {
    errorMsg.value = 'Please select at least one metric type'
    return
  }

  const startTs = new Date(startTime.value).getTime()
  const endTs = new Date(endTime.value).getTime()

  if (startTs >= endTs) {
    errorMsg.value = 'Start time must be before end time'
    return
  }

  isLoading.value = true
  try {
    const data = await fetchHistory(
      selectedHost.value,
      startTs,
      endTs,
      metricTypes.value
    )
    historyData.value = data
  } catch (err) {
    errorMsg.value = 'Failed to fetch history data'
    console.error(err)
  } finally {
    isLoading.value = false
  }
}
</script>

<style scoped>
.history-panel {
  display: flex;
  flex-direction: column;
  gap: 20px;
}

.query-card {
  background: white;
  border-radius: 8px;
  padding: 20px;
  border: 1px solid #e5e7eb;
}

.query-card h3 {
  font-size: 16px;
  color: #374151;
  margin-bottom: 16px;
}

.form-row {
  display: grid;
  grid-template-columns: 1fr 1fr 1fr auto;
  gap: 16px;
  align-items: end;
}

.form-group {
  display: flex;
  flex-direction: column;
}

.form-group label {
  font-size: 14px;
  color: #000000ff;
  margin-bottom: 6px;
}

.form-group select,
.form-group input {
  padding: 10px;
  border: 1px solid #e5e7eb;
  border-radius: 6px;
  font-size: 14px;
  background: white;
  color: #374151;
}

.query-btn {
  padding: 10px 24px;
  background: #3b82f6;
  color: white;
  border: none;
  border-radius: 6px;
  font-size: 14px;
  font-weight: 500;
  cursor: pointer;
  transition: background 0.2s;
}

.query-btn:hover {
  background: #2563eb;
}

.query-btn:disabled {
  background: #d1d5db;
  cursor: not-allowed;
}

.metric-types {
  display: flex;
  align-items: center;
  gap: 16px;
  margin-top: 16px;
}

.metric-types > span {
  font-size: 14px;
  color: #374151;
}

.checkbox-label {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 14px;
  color: #374151;
  cursor: pointer;
}

.checkbox-label input {
  width: 16px;
  height: 16px;
}

.error-msg {
  background: #fef2f2;
  color: #dc2626;
  padding: 12px;
  border-radius: 6px;
}

.results-header {
  display: flex;
  align-items: baseline;
  gap: 8px;
  margin-bottom: 16px;
}

.results-header h3 {
  font-size: 16px;
  color: #374151;
  margin: 0;
}

.record-count {
  font-size: 14px;
  color: #6b7280;
}

.charts-row {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 16px;
}

.chart-card {
  background: white;
  border-radius: 8px;
  padding: 16px;
  border: 1px solid #e5e7eb;
}

.chart-card h4 {
  font-size: 14px;
  color: #374151;
  margin: 0 0 12px 0;
}

.empty-state {
  text-align: center;
  color: #9ca3af;
  padding: 40px;
  background: white;
  border-radius: 8px;
  border: 1px solid #e5e7eb;
}
</style>