const refreshInterval = 3000;
const aggregatorUrl = window.DASHBOARD_CONFIG.aggregatorUrl;

const hostColors = {};
const cpuDataMap = {};
const memDataMap = {};
const maxPoints = 50;
let tableInitialized = false;

const cpuCtx = document.getElementById('cpuChart').getContext('2d');
const memoryCtx = document.getElementById('memoryChart').getContext('2d');

const cpuChart = new Chart(cpuCtx, {
    type: 'line',
    data: { datasets: [] },
    options: {
        responsive: true,
        plugins: { legend: { display: true } },
        parsing: { xAxisKey: 'timestamp', yAxisKey: 'value' },
        scales: { x: { type: 'time', time: { unit: 'second' } }, 
                  y: { min: 0, max: 100 } 
        }
    }
});

const memoryChart = new Chart(memoryCtx, {
    type: 'line',
    data: { datasets: [] },
    options: {
        responsive: true,
        plugins: { legend: { display: true } },
        parsing: { xAxisKey: 'timestamp', yAxisKey: 'value' },
        scales: { x: { type: 'time', time: { unit: 'second' } }, 
                  y: { min: 0, max: 100 } 
        }
    }
});

function getHostColor(host) {
    if (!hostColors[host]) hostColors[host] = `rgb(${randomInt()},${randomInt()},${randomInt()})`;
    return hostColors[host];
}

function randomInt() { 
    return Math.floor(Math.random() * 200); 
}

function formatTimestamp(ts) {
    if (!ts) return '-';
    const date = new Date(ts);
    if (isNaN(date.getTime())) return '-';
    return date.toLocaleTimeString();
}

async function fetchHosts() {
    try {
        const res = await fetch(`${aggregatorUrl}/dashboard/hosts`);
        const data = await res.json();
        return data.hosts || [];
    } catch (err) {
        console.error('fetchHosts error', err);
        return [];
    }
}

async function fetchMetrics(host) {
    try {
        const cpuRes = await fetch(`${aggregatorUrl}/dashboard/cpu?h=${host}`);
        const memRes = await fetch(`${aggregatorUrl}/dashboard/memory?h=${host}`);
        const cpu = await cpuRes.json();
        const mem = await memRes.json();
        return {
            cpu: Array.isArray(cpu.cpu_data) ? cpu.cpu_data : [],
            memory: Array.isArray(mem.mem_data) ? mem.mem_data : []
        };
    } catch (err) {
        console.error(`fetchMetrics error for ${host}:`, err);
        return { cpu: [], memory: [] };
    }
}

async function initTable() {
  const tbody = document.querySelector('#metricsTable tbody');
  tbody.innerHTML = '';

  const hosts = await fetchHosts();
  for (const host of hosts) {
    const tr = document.createElement('tr');
    tr.setAttribute('data-host', host);
    tr.innerHTML = `
      <td>${host}</td>
      <td class="cpuValue">-</td>
      <td class="cpuTime">-</td>
      <td class="memValue">-</td>
      <td class="memTime">-</td>
    `;
    tbody.appendChild(tr);
  }
  tableInitialized = true;
}

function updateCell(cell, newValue) {
  const oldValue = cell.textContent;
  if (oldValue !== newValue) {
    cell.textContent = newValue;
    cell.style.backgroundColor = '#fff3cd'; 
    setTimeout(() => { cell.style.backgroundColor = ''; }, 400);
  }
}

async function refreshTable() {
  const hosts = await fetchHosts();
  const tbody = document.querySelector('#metricsTable tbody');

  for (const host of hosts) {
    let row = document.querySelector(`tr[data-host="${host}"]`);
    if (!row) {
      row = document.createElement('tr');
      row.setAttribute('data-host', host);
      row.innerHTML = `
        <td>${host}</td>
        <td class="cpuValue">-</td>
        <td class="cpuTime">-</td>
        <td class="memValue">-</td>
        <td class="memTime">-</td>
      `;
      tbody.appendChild(row);
    }
  }

  for (const host of hosts) {
    const { cpu, memory } = await fetchMetrics(host);
    cpuDataMap[host] = cpu.slice(-maxPoints);
    memDataMap[host] = memory.slice(-maxPoints);

    const latestCpu = cpu[cpu.length - 1] || {};
    const latestMem = memory[memory.length - 1] || {};

    const row = document.querySelector(`tr[data-host="${host}"]`);
    if (row) {
      updateCell(row.querySelector('.cpuValue'), latestCpu.value?.toFixed(2) ?? '-');
      updateCell(row.querySelector('.cpuTime'), formatTimestamp(latestCpu.timestamp));
      updateCell(row.querySelector('.memValue'), latestMem.value?.toFixed(2) ?? '-');
      updateCell(row.querySelector('.memTime'), formatTimestamp(latestMem.timestamp));
    }
  }
}

function updateCharts() {
  cpuChart.data.datasets = Object.keys(cpuDataMap).map(host => ({
    label: host,
    data: cpuDataMap[host],
    borderColor: getHostColor(host),
    fill: false,
    tension: 0.3
  }));
  cpuChart.update();

  memoryChart.data.datasets = Object.keys(memDataMap).map(host => ({
    label: host,
    data: memDataMap[host],
    borderColor: getHostColor(host),
    fill: false,
    tension: 0.3
  }));
  memoryChart.update();
}

async function refresh() {
  if (!tableInitialized) {
    await initTable();
  }
  await refreshTable();
  updateCharts();
}

setInterval(refresh, refreshInterval);
refresh();