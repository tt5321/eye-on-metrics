# break_the_system.py
import requests
import threading
import time

def hammer_aggregator(thread_id, aggregator_url, stop_event):
    """Send requests as fast as possible"""
    count = 0
    while not stop_event.is_set():
        # Large batch with lots of data points
        batch = {
            "hostname": f"hammer-{thread_id}-{count % 100}",
            "cpu": [{"timestamp": int(time.time() * 1000) + i, "value": 50.0} for i in range(50)],
            "memory": [{"timestamp": int(time.time() * 1000) + i, "value": 60.0} for i in range(50)],
            "sent_at": int(time.time() * 1000)
        }
        
        try:
            requests.post(f"{aggregator_url}/collector", json=batch, timeout=1)
            count += 1
        except:
            pass

aggregator_url = "http://metrics-aggregator-alb-922113154.us-east-1.elb.amazonaws.com:8080"

print("="*60)
print("SYSTEM BREAKER - EXTREME LOAD TEST")
print("="*60)
print("\nThis will hammer your system with:")
print("- 20 concurrent threads")
print("- Each sending requests as fast as possible")
print("- Large payloads (50 data points per batch)")
print("\nExpected: 1000+ requests/second")
print("\nWATCH CLOUDWATCH - CPU/Memory WILL spike!")
print("="*60)

input("\nPress Enter to START HAMMERING...")

stop_event = threading.Event()
threads = []

# Start 20 threads
print("\nStarting 20 hammer threads...")
for i in range(800):
    t = threading.Thread(target=hammer_aggregator, args=(i, aggregator_url, stop_event))
    t.start()
    threads.append(t)
    print(f"Thread {i+1} started")

print("\n🔨 HAMMERING FOR 3 MINUTES...")
print("Keep refreshing CloudWatch!\n")

# Run for 3 minutes
time.sleep(180)

print("\nStopping threads...")
stop_event.set()

for t in threads:
    t.join()

print("\n✅ Test complete!")
print("Check CloudWatch for CPU/Memory spike!")
print("Check aggregator logs for any errors")