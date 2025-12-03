# eye-on-metrics
A scalable CPU & memory monitoring system that collects and displays metrics from multiple nodes in real time.

## Setup
1. Deploy the services using Terraform
    ```
    cd src/terraform/
    terraform init
    terraform apply -auto-approve
    ```
    This will create an ECS cluster and deploy one aggregator, one collector, and one dashboard task.  
    Record the "api_gateway_url", "sqs_queue_url"
    - Note: You can configure the following configurations
        - Collector configurations:
            - collect_interval: Interval (in seconds) at which the collector collects metrics
            - batch_size: Number of metrics sent to SQS per batch
        - Aggregator configurations:
            - aggregator_get_metric_limit: Maximum number of metrics retrieved when calling aggregator endpoints (/dashboard/cpu, /dashboard/memory)
            - aggregator_worker_per_instance: Number of threads per aggregator instance to poll SQS
        - Redis configurations:
            - redis_num_node_groups: Number of Redis node groups (shards) (<3 use single Redis, ≥3 use Redis Cluster)
            - redis_replicas_per_node_group: Number of replicas per node group

2. Access the Dashboard
    Open a web browser and go to:
    ```
    http://<dashboard_url>/dashboard.html
    ```

## Add Another Local Collector
1. Make sure your local machine has AWS creditials
2. Go to the test-collector directory
    ```
    cd src/test-collector/
    ```
3. Update environment variables
    Edit the .env file and set: 
    ```
    SQS_QUEUE_URL="<SQS_QUEUE_URL>"
    ```
    Replace "<SQS_QUEUE_URL>" with the "sqs_queue_url"
4. Run the collector locally
    ```
    go run main.go
    ```