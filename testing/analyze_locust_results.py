# analyze_locust_results.py
import csv
import os

def analyze_locust_results(results_dir="locust_results"):
    """Analyze Locust CSV results and print summary"""
    
    print("\n" + "="*80)
    print("LOCUST API LOAD TEST RESULTS")
    print("="*80 + "\n")
    
    test_configs = [
        {"users": 10, "prefix": "results_10users"},
        {"users": 25, "prefix": "results_25users"},
        {"users": 50, "prefix": "results_50users"}
    ]
    
    all_results = []
    
    for config in test_configs:
        stats_file = f"{results_dir}/{config['prefix']}_stats.txt"
        
        if not os.path.exists(stats_file):
            print(f"Warning: {stats_file} not found\n")
            continue
        
        print(f"\n{'─'*80}")
        print(f"Test Configuration: {config['users']} Concurrent Users")
        print(f"{'─'*80}")
        
        with open(stats_file, 'r') as f:
            reader = csv.DictReader(f)
            rows = list(reader)
            
            # Filter out aggregated row for endpoint details
            endpoint_rows = [r for r in rows if r['Type'] == 'GET' and r['Name'] != 'Aggregated']
            
            if endpoint_rows:
                print(f"\n{'Endpoint':<30} {'Requests':<10} {'Fails':<8} {'Avg(ms)':<10} {'P95(ms)':<10} {'P99(ms)':<10}")
                print("─" * 80)
                
                for row in endpoint_rows:
                    endpoint = row['Name'][:28]
                    requests = row['Request Count']
                    fails = row['Failure Count']
                    avg = float(row['Average Response Time']) if row['Average Response Time'] else 0
                    p95 = float(row['95%']) if row['95%'] else 0
                    p99 = float(row['99%']) if row['99%'] else 0
                    
                    print(f"{endpoint:<30} {requests:<10} {fails:<8} {avg:<10.0f} {p95:<10.0f} {p99:<10.0f}")
            
            # Print aggregated stats
            agg_row = next((r for r in rows if r['Name'] == 'Aggregated'), None)
            if agg_row:
                total_requests = int(agg_row['Request Count'])
                total_failures = int(agg_row['Failure Count'])
                failure_rate = (total_failures / total_requests * 100) if total_requests > 0 else 0
                
                print("\n" + "─" * 80)
                print("AGGREGATED STATISTICS:")
                print(f"  Total Requests:    {agg_row['Request Count']}")
                print(f"  Total Failures:    {agg_row['Failure Count']}")
                print(f"  Failure Rate:      {failure_rate:.2f}%")
                print(f"  Avg Response Time: {float(agg_row['Average Response Time']):.0f}ms")
                print(f"  P50 Response Time: {float(agg_row['50%']):.0f}ms")
                print(f"  P95 Response Time: {float(agg_row['95%']):.0f}ms")
                print(f"  P99 Response Time: {float(agg_row['99%']):.0f}ms")
                print(f"  Requests/sec:      {float(agg_row['Requests/s']):.2f}")
                
                # Store for summary
                all_results.append({
                    "users": config['users'],
                    "requests": total_requests,
                    "failures": total_failures,
                    "failure_rate": failure_rate,
                    "avg_time": float(agg_row['Average Response Time']),
                    "p95_time": float(agg_row['95%']),
                    "p99_time": float(agg_row['99%']),
                    "rps": float(agg_row['Requests/s'])
                })
                
                # Pass/Fail criteria
                print("\n  Status: ", end="")
                if failure_rate < 2 and float(agg_row['95%']) < 2000:
                    print("PASS")
                elif failure_rate < 5 and float(agg_row['95%']) < 3000:
                    print("WARNING - Acceptable but not ideal")
                else:
                    print("FAIL - High failure rate or latency")
    
    # Summary comparison
    if all_results:
        print("\n" + "="*80)
        print("PERFORMANCE COMPARISON")
        print("="*80)
        print(f"\n{'Users':<8} {'Requests':<10} {'Fails':<8} {'Fail%':<8} {'Avg(ms)':<10} {'P95(ms)':<10} {'RPS':<8}")
        print("─" * 80)
        for r in all_results:
            print(f"{r['users']:<8} {r['requests']:<10} {r['failures']:<8} {r['failure_rate']:<8.2f} {r['avg_time']:<10.0f} {r['p95_time']:<10.0f} {r['rps']:<8.2f}")
        
        print("\n" + "="*80)
        print("KEY FINDINGS")
        print("="*80)
        
        # Analyze degradation
        if len(all_results) >= 2:
            degradation = ((all_results[-1]['avg_time'] - all_results[0]['avg_time']) / all_results[0]['avg_time']) * 100
            print(f"\n  Response Time Degradation: {degradation:.1f}%")
            print(f"    (from {all_results[0]['users']} users to {all_results[-1]['users']} users)")
            
            if degradation < 50:
                print(f"   System scales well under load")
            elif degradation < 100:
                print(f"   Moderate performance impact")
            else:
                print(f"   Significant performance degradation")
        
        # Max capacity
        passing_tests = [r for r in all_results if r['failure_rate'] < 2 and r['p95_time'] < 2000]
        if passing_tests:
            max_users = max(r['users'] for r in passing_tests)
            print(f"\n  Maximum Capacity: {max_users} concurrent users")
            print(f"    (with <2% error rate and <2s p95 latency)")
    
    print("\n" + "="*80)
    print("\nDetailed HTML reports: locust_results/report_*.html")
    print("="*80 + "\n")

if __name__ == "__main__":
    analyze_locust_results()