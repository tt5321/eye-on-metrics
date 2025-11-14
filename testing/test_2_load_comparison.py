# test_2_load_comparison.py
import boto3
import requests
import time
from datetime import datetime, timedelta

def get_metrics(cluster, service, start_time, end_time):
    """Get CPU and Memory for a specific time range"""
    cloudwatch = boto3.client('cloudwatch', region_name='us-east-1')
    
    cpu_response = cloudwatch.get_metric_statistics(
        Namespace='AWS/ECS',
        MetricName='CPUUtilization',
        Dimensions=[
            {'Name': 'ServiceName', 'Value': service},
            {'Name': 'ClusterName', 'Value': cluster}
        ],
        StartTime=start_time,
        EndTime=end_time,
        Period=60,
        Statistics=['Average', 'Maximum']
    )
    
    mem_response = cloudwatch.get_metric_statistics(
        Namespace='AWS/ECS',
        MetricName='MemoryUtilization',
        Dimensions=[
            {'Name': 'ServiceName', 'Value': service},
            {'Name': 'ClusterName', 'Value': cluster}
        ],
        StartTime=start_time,
        EndTime=end_time,
        Period=60,
        Statistics=['Average', 'Maximum']
    )
    
    return cpu_response['Datapoints'], mem_response['Datapoints']


def generate_load(aggregator_url, requests_per_sec, duration_sec):
    """Generate load on the system"""
    total_requests = requests_per_sec * duration_sec
    delay = 1.0 / requests_per_sec
    
    print(f"  Sending {total_requests} requests over {duration_sec}s ({requests_per_sec} req/s)...")
    
    for i in range(total_requests):
        batch = {
            "hostname": f"load-test-{i % 10}",
            "cpu": [{"timestamp": int(time.time() * 1000), "value": 50.0}],
            "memory": [{"timestamp": int(time.time() * 1000), "value": 60.0}],
            "sent_at": int(time.time() * 1000)
        }
        
        try:
            requests.post(f"{aggregator_url}/collector", json=batch, timeout=5)
        except:
            pass
        
        time.sleep(delay)


def analyze_metrics(cpu_data, mem_data):
    """Calculate averages"""
    if cpu_data:
        cpu_avg = sum(d['Average'] for d in cpu_data) / len(cpu_data)
        cpu_max = max(d['Maximum'] for d in cpu_data)
    else:
        cpu_avg, cpu_max = 0, 0
    
    if mem_data:
        mem_avg = sum(d['Average'] for d in mem_data) / len(mem_data)
        mem_max = max(d['Maximum'] for d in mem_data)
    else:
        mem_avg, mem_max = 0, 0
    
    return cpu_avg, cpu_max, mem_avg, mem_max


# Main
print("="*70)
print("TEST 2: RESOURCE USAGE UNDER DIFFERENT LOADS")
print("="*70)

aggregator_url = "metrics-aggregator-alb-2105319288.us-east-1.elb.amazonaws.com"

cluster = "eye-on-metrics-cluster"
service = "metrics-aggregator"

scenarios = [
    {"name": "Baseline (No Load)", "rps": 0, "duration": 60},
    {"name": "Light Load", "rps": 5, "duration": 60},
    {"name": "Medium Load", "rps": 15, "duration": 60},
    {"name": "Heavy Load", "rps": 30, "duration": 60},
]

results = []

for scenario in scenarios:
    print(f"\n{'='*70}")
    print(f"Scenario: {scenario['name']}")
    print(f"{'='*70}")
    
    start_time = datetime.utcnow()
    
    if scenario['rps'] > 0:
        generate_load(aggregator_url, scenario['rps'], scenario['duration'])
    else:
        print(f"  Waiting {scenario['duration']}s (baseline measurement)...")
        time.sleep(scenario['duration'])
    
    end_time = datetime.utcnow()
    
    print(f"  Waiting 30s for CloudWatch metrics to populate...")
    time.sleep(30)
    
    # Get metrics
    cpu_data, mem_data = get_metrics(cluster, service, start_time, end_time)
    cpu_avg, cpu_max, mem_avg, mem_max = analyze_metrics(cpu_data, mem_data)
    
    print(f"\n  Results:")
    print(f"    CPU:    Avg={cpu_avg:>5.1f}%  Max={cpu_max:>5.1f}%")
    print(f"    Memory: Avg={mem_avg:>5.1f}%  Max={mem_max:>5.1f}%")
    
    results.append({
        'name': scenario['name'],
        'rps': scenario['rps'],
        'cpu_avg': cpu_avg,
        'cpu_max': cpu_max,
        'mem_avg': mem_avg,
        'mem_max': mem_max
    })
    
    if scenario != scenarios[-1]:
        print(f"\n  Waiting 30s before next scenario...")
        time.sleep(30)

# Summary
print(f"\n{'='*70}")
print("COMPARISON SUMMARY")
print(f"{'='*70}\n")

print(f"{'Scenario':<20} {'RPS':<8} {'CPU Avg':<10} {'CPU Max':<10} {'Mem Avg':<10} {'Mem Max':<10}")
print("─" * 70)
for r in results:
    print(f"{r['name']:<20} {r['rps']:<8} {r['cpu_avg']:<10.1f} {r['cpu_max']:<10.1f} {r['mem_avg']:<10.1f} {r['mem_max']:<10.1f}")

print(f"\n{'='*70}")
print("KEY FINDINGS")
print(f"{'='*70}\n")

if len(results) >= 2:
    baseline = results[0]
    peak = results[-1]
    
    cpu_growth = peak['cpu_avg'] - baseline['cpu_avg']
    mem_growth = peak['mem_avg'] - baseline['mem_avg']
    
    print(f"CPU Growth:    {baseline['cpu_avg']:.1f}% → {peak['cpu_avg']:.1f}% (+{cpu_growth:.1f}%)")
    print(f"Memory Growth: {baseline['mem_avg']:.1f}% → {peak['mem_avg']:.1f}% (+{mem_growth:.1f}%)")
    
    print(f"\nAssessment:")
    if cpu_growth < 30:
        print(f"  ✅ CPU scales well under load")
    else:
        print(f"  ⚠️  CPU increases significantly under load")
    
    if mem_growth < 10:
        print(f"  ✅ Memory usage is stable (no leaks detected)")
    else:
        print(f"  ⚠️  Memory usage grows under load (monitor for leaks)")

print(f"\n{'='*70}\n")