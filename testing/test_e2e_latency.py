# test_e2e_latency.py
import time
import requests
import statistics
from datetime import datetime

def test_end_to_end_latency():
    """
    Test E2E latency for your ECS-based monitoring system
    
    This measures:
    1. How long POST /collector takes (network + aggregator processing)
    2. How long until data appears in GET /dashboard/cpu (batching delay)
    3. Total user-perceived latency
    """
    print("="*70)
    print("End-to-End Latency Test - ECS Infrastructure")
    print("="*70)
    print()
    

    ALB_DNS = "metrics-aggregator-alb-2105319288.us-east-1.elb.amazonaws.com"
    aggregator_url = f"http://{ALB_DNS}"
    
    # Test configuration
    test_host = "e2e-test-host"
    num_tests = 10
    
    print(f"Configuration:")
    print(f"  Aggregator URL: {aggregator_url}")
    print(f"  Test hostname:  {test_host}")
    print(f"  Number of tests: {num_tests}")
    print(f"  Region: us-east-1")
    print("Verifying system accessibility...")
    try:
        health_response = requests.get(f"{aggregator_url}/health", timeout=5)
        if health_response.status_code == 200:
            print(" Aggregator is responding")
        else:
            print(f" Aggregator returned status {health_response.status_code}")
    except Exception as e:
        print(f" Cannot reach aggregator: {e}")
        print("\n  Troubleshooting:")
        print(f"    1. Check if ALB is running: curl {aggregator_url}/health")
        print(f"    2. Check security groups allow your IP")
        print(f"    3. Wait 2-3 minutes after terraform apply")
        return
    
    # Check if any collectors are reporting
    try:
        hosts_resp = requests.get(f"{aggregator_url}/dashboard/hosts", timeout=5)
        if hosts_resp.status_code == 200:
            hosts = hosts_resp.json().get("hosts", [])
            print(f" Active collectors: {len(hosts)}")
            if hosts:
                print(f"     Hosts: {', '.join(hosts[:5])}")
        else:
            print("No collectors detected yet")
    except Exception as e:
        print(f"Could not fetch hosts: {e}")
    
    print()
    print("="*70)
    print("Starting latency measurements...")
    print("="*70)
    print()
    print(f"{'#':<4} {'POST(ms)':<12} {'Wait(ms)':<12} {'Total(ms)':<12} {'Status':<10}")
    print("-"*70)
    
    measurements = []
    failed_tests = []
    
    for i in range(num_tests):
        test_num = i + 1
        
        # Create a batch with current timestamp
        send_timestamp = int(time.time() * 1000)  # milliseconds
        
        batch = {
            "hostname": test_host,
            "cpu": [
                {"timestamp": send_timestamp, "value": 45.0 + (i * 0.5)}
            ],
            "memory": [
                {"timestamp": send_timestamp, "value": 60.0 + (i * 0.5)}
            ],
            "sent_at": send_timestamp
        }
        
        # Step 1: Send batch to aggregator
        post_start_time = time.time()
        
        try:
            post_response = requests.post(
                f"{aggregator_url}/collector",
                json=batch,
                timeout=10
            )
            post_latency_ms = (time.time() - post_start_time) * 1000
            
            if post_response.status_code != 200:
                print(f"{test_num:<4} POST failed: HTTP {post_response.status_code}")
                failed_tests.append(test_num)
                continue
                
        except requests.exceptions.Timeout:
            print(f"{test_num:<4} POST timeout (>10s)")
            failed_tests.append(test_num)
            continue
        except Exception as e:
            print(f"{test_num:<4} POST error: {str(e)[:40]}")
            failed_tests.append(test_num)
            continue
        
        # Step 2: Poll dashboard API until data appears
        query_start_time = time.time()
        data_found = False
        max_wait_seconds = 60  # Wait up to 60 seconds
        poll_interval = 0.5  # Check every 500ms
        
        while (time.time() - query_start_time) < max_wait_seconds:
            try:
                api_response = requests.get(
                    f"{aggregator_url}/dashboard/cpu?h={test_host}&l=20",
                    timeout=5
                )
                
                if api_response.status_code == 200:
                    data = api_response.json()
                    cpu_data = data.get("cpu_data", [])
                    
                    # Look for our specific timestamp
                    for point in cpu_data:
                        if point.get("timestamp") == send_timestamp:
                            data_found = True
                            wait_latency_ms = (time.time() - query_start_time) * 1000
                            total_latency_ms = post_latency_ms + wait_latency_ms
                            
                            measurements.append({
                                "test": test_num,
                                "post_ms": post_latency_ms,
                                "wait_ms": wait_latency_ms,
                                "total_ms": total_latency_ms,
                                "timestamp": send_timestamp
                            })
                            
                            # Status indicator
                            if total_latency_ms < 10000:
                                status = "Fast"
                            elif total_latency_ms < 27000:
                                status = "OK"
                            elif total_latency_ms < 35000:
                                status = "Slow"
                            else:
                                status = "Too slow"
                            
                            print(f"{test_num:<4} {post_latency_ms:<11.0f} {wait_latency_ms:<11.0f} {total_latency_ms:<11.0f} {status}")
                            break
                    
                    if data_found:
                        break
                        
            except Exception as e:
                # Continue polling even if one request fails
                pass
            
            time.sleep(poll_interval)
        
        if not data_found:
            elapsed = time.time() - query_start_time
            print(f"{test_num:<4} Data not found after {elapsed:.0f}s ")
            failed_tests.append(test_num)
        
        # Brief pause between tests
        time.sleep(2)
    
    # Analysis
    print()
    print("="*70)
    print("RESULTS SUMMARY")
    print("="*70)
    print()
    
    if measurements:
        num_success = len(measurements)
        print(f"Successful tests: {num_success}/{num_tests}")
        
        if failed_tests:
            print(f"Failed tests: {failed_tests}")
        
        print()
        
        # Calculate statistics
        post_times = [m["post_ms"] for m in measurements]
        wait_times = [m["wait_ms"] for m in measurements]
        total_times = [m["total_ms"] for m in measurements]
        
        print("Latency Statistics:")
        print(f"  POST to Aggregator:")
        print(f"    Average:  {statistics.mean(post_times):>8.0f}ms")
        print(f"    Min:      {min(post_times):>8.0f}ms")
        print(f"    Max:      {max(post_times):>8.0f}ms")
        print()
        print(f"  Wait for Data Visible (batching delay):")
        print(f"    Average:  {statistics.mean(wait_times):>8.0f}ms ({statistics.mean(wait_times)/1000:.1f}s)")
        print(f"    Min:      {min(wait_times):>8.0f}ms")
        print(f"    Max:      {max(wait_times):>8.0f}ms")
        print()
        print(f"  Total End-to-End Latency:")
        print(f"    Average:  {statistics.mean(total_times):>8.0f}ms ({statistics.mean(total_times)/1000:.1f}s)")
        print(f"    Min:      {min(total_times):>8.0f}ms")
        print(f"    Max:      {max(total_times):>8.0f}ms")
        
        print()
        print("="*70)
        print("INTERPRETATION")
        print("="*70)
        print()
        
        avg_total = statistics.mean(total_times)
        avg_wait = statistics.mean(wait_times)
        
        print("What the numbers mean:")
        print(f"  • POST latency (~{statistics.mean(post_times):.0f}ms):")
        print(f"    Network + aggregator processing time")
        print()
        print(f"  • Wait time (~{avg_wait/1000:.1f}s):")
        print(f"    This is mainly the BATCHING DELAY")
        print(f"    Collector collects BATCH_SIZE points before sending")
        print(f"    With COLLECT_INTERVAL=5s, BATCH_SIZE=5:")
        print(f"    → Takes ~25 seconds to accumulate 5 points")
        print()
        print(f"  • Total latency (~{avg_total/1000:.1f}s):")
        print(f"    What end users experience")
        print(f"    Time from metric collection to dashboard visibility")
        print("="*70)
        print("ASSESSMENT")
        print("="*70)

        if avg_total < 10000:
            print("EXCELLENT: Near real-time monitoring (< 10s)")
            print("   Users will experience responsive, live updates")
        elif avg_total < 27000:
            print("GOOD: Acceptable for monitoring (< 27s)")
            print("   Suitable for most monitoring use cases")
        elif avg_total < 35000:
            print("ACCEPTABLE: Noticeable delay (< 35s)")
            print("   May feel slow for real-time monitoring")
            print("   Recommendations:")
            print("   • Reduce COLLECT_INTERVAL to 1-2s")
            print("   • Reduce BATCH_SIZE to 2-3")
            print("   • Trade-off: More frequent updates = more load")
        else:
            print("POOR: High latency (> 35s)")
            print("   Too slow for effective real-time monitoring")
            print("   Required actions:")
            print("   • Review collector configuration")
            print("   • Check for network issues")
            print("   • Consider architectural changes")
        
    else:
        print("No successful measurements")
        print("Possible issues:")
        print("  1. Collectors may not be running")
        print("  2. Aggregator may be overloaded")
        print("  3. Redis may have issues")
        print("  4. Network connectivity problems")
        print("Debug steps:")
        print(f"  curl {aggregator_url}/health")
        print(f"  curl {aggregator_url}/dashboard/hosts")
        print(f"  Check ECS task logs in AWS Console")

if __name__ == "__main__":
    test_end_to_end_latency()