<template>
  <div class="chart-container">
    <Line :data="chartData" :options="chartOptions" />
  </div>
</template>

<script setup>
import { computed } from 'vue'
import { Line } from 'vue-chartjs'
import {
  Chart as ChartJS,
  LineElement,
  PointElement,
  LinearScale,
  TimeScale,
  Title,
  Tooltip,
  Legend
} from 'chart.js'
import 'chartjs-adapter-date-fns'


ChartJS.register(
  LineElement,
  PointElement,
  LinearScale,
  TimeScale,
  Title,
  Tooltip,
  Legend
)


const props = defineProps({
  // data format: { 'host1': [{timestamp, value}, ...], 'host2': [...] }
  dataMap: {
    type: Object,
    required: true
  },
  title: {
    type: String,
    default: ''
  },
  colors: {
    type: Object,
    default: () => ({})
  }
})

const chartData = computed(() => {
  const datasets = Object.keys(props.dataMap).map(host => ({
    label: host,
    data: props.dataMap[host].map(d => ({
      x: d.timestamp,
      y: d.value
    })),
    borderColor: props.colors[host] || '#3b82f6',
    backgroundColor: 'transparent',
    tension: 0.3,
    pointRadius: 2
  }))

  return { datasets }
})


const chartOptions = {
  responsive: true,
  maintainAspectRatio: false,
  plugins: {
    legend: {
      display: true,
      position: 'bottom',
      align: 'start',
        labels: {
        color: '#374151'
      }
    },
    title: {
      display: !!props.title,
      text: props.title,
      color: '#374151'
    }
  },
  scales: {
    x: {
      type: 'time',
      time: {
        unit: 'second',
        displayFormats: {
          second: 'HH:mm:ss',
          minute: 'HH:mm',
          hour: 'MM/dd HH:mm',
          day: 'MM/dd'
        }
      },
      title: {
        display: true,
        text: 'Time',
        color: '#374151'
      },
      ticks: {
        color: '#374151'
      }
    },
    y: {
      min: 0,
      max: 100,
      title: {
        display: false,
        text: '%',
        color: '#374151'
      },
      ticks: {
        color: '#374151'
      }
    }
  }
}
</script>

<style scoped>
.chart-container {
  height: 250px;
  width: 100%;
}
</style>