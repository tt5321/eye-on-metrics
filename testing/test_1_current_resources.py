# test_1_current_resources.py
import boto3
from datetime import datetime, timedelta

def get_metrics(cluster, service):
    """Get last 5 minutes of CPU and Memory metrics"""
    cloudwatch = boto3.client('cloudwatch', region_name='us-east-1')
    
    end_time = datetime.utcnow()
    start_time = end_time - timedelta(minutes=5)
    
    # CPU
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
    
    # Memory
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


def print_metrics(title, cpu_data, mem_data):
    """Print metrics nicely"""
    print(f"\n{'='*70}")
    print(f"{title}")
    print(f"{'='*70}")
    
    if cpu_data:
        cpu_avgs = [d['Average'] for d in cpu_data]
        cpu_maxs = [d['Maximum'] for d in cpu_data]
        avg_cpu = sum(cpu_avgs) / len(cpu_avgs)
        max_cpu = max(cpu_maxs)
        
        print(f"  CPU Utilization:")
        print(f"    Average: {avg_cpu:>6.2f}%")
        print(f"    Maximum: {max_cpu:>6.2f}%")
        
        # Assessment
        if avg_cpu < 20:
            print(f"    Status:  ✅ Low usage - plenty of capacity")
        elif avg_cpu < 50:
            print(f"    Status:  ✅ Moderate usage - healthy")
        elif avg_cpu < 80:
            print(f"    Status:  ⚠️  High usage - monitor closely")
        else:
            print(f"    Status:  ❌ Very high - may need scaling")
    else:
        print(f"  CPU:  ⚠️  No data available (service may be starting)")
    
    if mem_data:
        mem_avgs = [d['Average'] for d in mem_data]
        mem_maxs = [d['Maximum'] for d in mem_data]
        avg_mem = sum(mem_avgs) / len(mem_avgs)
        max_mem = max(mem_maxs)
        
        print(f"\n  Memory Utilization:")
        print(f"    Average: {avg_mem:>6.2f}%")
        print(f"    Maximum: {max_mem:>6.2f}%")
        
        # Assessment
        if avg_mem < 30:
            print(f"    Status:  ✅ Low usage - plenty of memory")
        elif avg_mem < 70:
            print(f"    Status:  ✅ Moderate usage - healthy")
        elif avg_mem < 90:
            print(f"    Status:  ⚠️  High usage - monitor for leaks")
        else:
            print(f"    Status:  ❌ Very high - may need more memory")
    else:
        print(f"  Memory: ⚠️  No data available (service may be starting)")


# Main
print("="*70)
print("TEST 1: CURRENT RESOURCE SNAPSHOT")
print("="*70)
print("\nChecking last 5 minutes of CloudWatch data...")

cluster = "eye-on-metrics-cluster"

# Check Aggregator
print("\n[1/2] Aggregator Service")
cpu_data, mem_data = get_metrics(cluster, "metrics-aggregator")
print_metrics("AGGREGATOR RESOURCES", cpu_data, mem_data)

# Check Collector
print("\n[2/2] Collector Service")
cpu_data, mem_data = get_metrics(cluster, "metrics-collector")
print_metrics("COLLECTOR RESOURCES", cpu_data, mem_data)

print(f"\n{'='*70}")
print("SUMMARY")
print(f"{'='*70}")
print("\nThis snapshot shows current resource usage.")
print("Run Test 2 to see how resources change under different loads.")
print(f"{'='*70}\n")