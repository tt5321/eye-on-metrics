// get aggregator api from environment
const AGGREGATOR_API = window.__AGGREGATOR_URL_BASE__;

// get host list (API fetch)
export async function fetchHosts() {
    try {
        const res = await fetch(`${AGGREGATOR_API}/dashboard/hosts`);
        const data = await res.json();
        return data.hosts || [];
    } catch (err) {
        console.error('fetchHosts error:', err);
        return [];
    }
}

// get real-time metrics from a host
export async function fetchMetrics(host) {
    try {
        const cpuRes = await fetch(`${AGGREGATOR_API}/dashboard/cpu?h=${host}`);
        const memRes = await fetch(`${AGGREGATOR_API}/dashboard/memory?h=${host}`);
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

// get CPU history data
export async function fetchCpuHistory(host, startTime, endTime) {
  try {
    const res = await fetch(
      `${AGGREGATOR_API}/dashboard/cpu/range?h=${host}&start=${startTime}&end=${endTime}`
    );
    const data = await res.json();
    return {
      host: host,
      metrics: Array.isArray(data.metrics) ? data.metrics : [],
    };
  } catch (err) {
    console.error('fetchCpuHistory error:', err);
    return { host: host, metrics: [] };
  }
}

// get Memory history data
export async function fetchMemoryHistory(host, startTime, endTime) {
  try {
    const res = await fetch(
      `${AGGREGATOR_API}/dashboard/memory/range?h=${host}&start=${startTime}&end=${endTime}`        
    );
    const data = await res.json();
    return {
      host: host,
      metrics: Array.isArray(data.metrics) ? data.metrics : [],
    };
  } catch (err) {
    console.error('fetchMemoryHistory error:', err);
    return { host: host, metrics: []};
  }
}

// fetch history based on specified metric (metricTypes: ['cpu'] or ['memory'] or ['cpu', 'memory'])
export async function fetchHistory(host, startTime, endTime, metricTypes = ['cpu', 'memory']) {
    const result = { host: host, cpu: [], memory: []};

    try {
        if (metricTypes.includes('cpu')) {
            const cpuData = await fetchCpuHistory(host, startTime, endTime);
            result.cpu = cpuData.metrics;
        }

        if (metricTypes.includes('memory')) {
            const memData = await fetchMemoryHistory(host, startTime, endTime);
            result.memory = memData.metrics;
        }

        return result;
    } catch (err) {
        console.error('fetchHistory error:', err);
        return result;
    }
}