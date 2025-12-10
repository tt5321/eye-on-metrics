<template>
  <div class="host-selector">
    <h3>Select Host(s)</h3>
    <div class="host-buttons">
      <button
        v-for="host in hosts"
        :key="host"
        :class="['host-btn', { active: selectedHosts.includes(host) }]"
        :style="selectedHosts.includes(host) ? { backgroundColor: colors[host] } : {}"
        @click="toggleHost(host)"
      >
        {{ host }}
      </button>
    </div>
  </div>
</template>

<script setup>
const props = defineProps({
  hosts: {
    type: Array,
    required: true
  },
  selectedHosts: {
    type: Array,
    required: true
  },
  colors: {
    type: Object,
    default: () => ({})
  }
})


const emit = defineEmits(['update:selectedHosts'])

function toggleHost(host) {
  const current = [...props.selectedHosts]
  const index = current.indexOf(host)
  
  if (index === -1) {
    current.push(host)
  } else {
    current.splice(index, 1)
  }
  
  emit('update:selectedHosts', current)
}
</script>

<style scoped>
.host-selector {
  background: white;
  border-radius: 8px;
  padding: 16px;
  box-shadow: 0 1px 3px rgba(0, 0, 0, 0.1);
  margin-bottom: 16px;
}

.host-selector h3 {
  margin: 0 0 12px 0;
  font-size: 16px;
}

.host-buttons {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.host-btn {
  padding: 8px 16px;
  border: 1px solid #ddd;
  border-radius: 6px;
  background: white;
  cursor: pointer;
  font-size: 14px;
  transition: all 0.2s;
}

.host-btn:hover {
  background: #f5f5f5;
}

.host-btn.active {
  color: white;
  border-color: transparent;
}
</style>