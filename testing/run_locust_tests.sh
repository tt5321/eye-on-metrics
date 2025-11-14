#!/bin/bash

# run_locust_tests.sh - Run Locust load tests

# Get ALB DNS from terraform
cd ../terraform/
ALB_DNS="metrics-aggregator-alb-922113154.us-east-1.elb.amazonaws.com"
cd ../testing/

HOST="http://$ALB_DNS"
RESULTS_DIR="locust_results"

# Create results directory
mkdir -p $RESULTS_DIR

echo "=========================================="
echo "Starting Locust API Load Tests"
echo "=========================================="
echo "Target: $HOST"
echo ""

# Test 1: 10 users
echo "Test 1/3: Running with 10 concurrent users..."
locust -f locustfile.py --host $HOST \
       --users 10 \
       --spawn-rate 2 \
       --run-time 3m \
       --headless \
       --html $RESULTS_DIR/report_10users.html \
       --csv $RESULTS_DIR/results_10users \
       2>&1 | tee $RESULTS_DIR/log_10users.txt

echo ""
echo "Test 1 complete. Waiting 30 seconds..."
sleep 30

# Test 2: 25 users
echo ""
echo "Test 2/3: Running with 25 concurrent users..."
locust -f locustfile.py --host $HOST \
       --users 25 \
       --spawn-rate 5 \
       --run-time 3m \
       --headless \
       --html $RESULTS_DIR/report_25users.html \
       --csv $RESULTS_DIR/results_25users \
       2>&1 | tee $RESULTS_DIR/log_25users.txt

echo ""
echo "Test 2 complete. Waiting 30 seconds..."
sleep 30

# Test 3: 50 users
echo ""
echo "Test 3/3: Running with 50 concurrent users..."
locust -f locustfile.py --host $HOST \
       --users 50 \
       --spawn-rate 10 \
       --run-time 3m \
       --headless \
       --html $RESULTS_DIR/report_50users.html \
       --csv $RESULTS_DIR/results_50users \
       2>&1 | tee $RESULTS_DIR/log_50users.txt

echo ""
echo "=========================================="
echo "All tests complete!"
echo "=========================================="
echo ""
echo "Results saved in: $RESULTS_DIR/"
echo "  - HTML reports: report_*.html"
echo "  - CSV data: results_*.csv"
echo "  - Logs: log_*.txt"