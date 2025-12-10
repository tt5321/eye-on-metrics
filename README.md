# Eye on Metrics
A scalable CPU & memory monitoring system that collects and displays metrics from multiple nodes in real time.

## Team
- Tiantian Ma - Application design and implementation
- Sree Nikitha Reddy - Experiment design and testing

## Why We Built
Running and testing distributed systems requires monitoring metrics across multiple instances and environments. For example, checking CPU usage on a local MacBook means opening Activity Monitor, while viewing memory on an Amazon ECS instance requires AWS monitoring tools or the CloudWatch dashboard. Engineers must switch between multiple interfaces to get a complete view of system performance, which is an inconvenient and time-consuming process.
To address this challenge, we propose "Eye on Metrics", a scalable metric monitoring system that allows users to add any number of targets and monitor their CPU and memory on a single dashboard in real time. By providing a unified platform that aggregates metrics from all instances, our system simplifies testing, improves performance observability, and accelerates issue detection and debugging.

-  Elevator Pitch Video: https://youtu.be/KS5rz_m5CyE

## System Design
- **Collector**: Each host runs a collector to gather local CPU and memory metrics and sends them to aggregators.
- **Aggregator**: Aggregators store metrics from collectors in a datastore (e.g., Redis) and provide APIs for the dashboard to query. The aggregator layer can scale out and scale in horizontally, and the underlying datastore should ensure shared, fault-tolerant, and distributed storage across multiple nodes (e.g., Redis Cluster).
- **Dashboard** - Dashboards display metrics from multiple hosts in real time. Users can select hosts to monitor resource usage and query metrics in a time range. The dashboard supports concurrent user access and can scale out to accommodate growing numbers of clients.

![Architecture Diagram](./img/architecture.png)

## Features
- Real-time metrics visualization
- Horizontal scaling for aggregators and dashboards
- Fault-tolerant storage with Redis Cluster
- One-click deployment via Terraform
- Asynchronous aggregation of metrics without blocking
- Support time range metric query

## Tech Stack
- **Collector**: Go
- **Aggregator**: Go / Go gin
- **Dashboard**: Vue + Vite
- **Message Queue**: AWS SQS
- **Datastore**: AWS ElastiCache Redis / Redis Cluster
- **Infrastructure**: Terraform, AWS ECS

## Setup
1. Deploy the services using Terraform
    ```
    cd src/terraform/
    terraform init
    terraform apply -auto-approve
    ```
    This will create an ECS cluster and deploy one aggregator, one collector, and one dashboard task by default.  
    Record the "api_gateway_url", "sqs_queue_url", "dashboard_url"

2. Access the Dashboard
    Open a web browser and go to: <dashboard_url>

## Configurable Parameters
The parameters can be configured in the  /src/terraform/variables.tf file

### Collector
| Parameter | Description |
|-----------|-------------|
| `collect_interval` | Interval (seconds) for metric collection |
| `batch_size` | Number of metrics sent to SQS per batch |

### Aggregator
| Parameter | Description |
|-----------|-------------|
| `aggregator_get_metric_limit` | Max metrics per /dashboard/cpu or /dashboard/mem API call |
| `aggregator_worker_per_instance` | SQS polling threads per instance |

### Redis
| Parameter | Description |
|-----------|-------------|
| `redis_num_node_groups` | Number of Redis node groups (shards) (<3 use single Redis, ≥3 use Redis Cluster) |
| `redis_replicas_per_node_group` | Number of replicas per node group |

### Services
| Parameter | Description |
|-----------|-------------|
| `desired_count` | the desired number of collector, aggregator, or dashboard |

## Add Another Local Collector
1. Make sure your local machine has AWS credentials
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

## Demo
### Realtime Monitoring
![Demo of Realtime Monitoring](./img/demo-realtime-monitoring.png)

### History Query
![Demo of History Query](./img/demo-history-query.png)

## Repository Structure
```
eye-on-metrics/
├── src/
│   ├── aggregator/          # Aggregator source code (Go)
│   ├── collector/           # Collector source code (Go)
│   ├── dashboard/           # Dashboard source code (Vue + Vite frontend)
│   │   ├── Dockerfile
│   │   ├── entrypoint.sh
│   │   ├── index.html
│   │   └── public/
│   │   └── src/
│   │       ├── App.vue
│   │       ├── api/
│   │       └── components/
│   ├── terraform/           # Infrastructure as Code
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── modules/
│   │       ├── alb/         # Application Load Balancer
│   │       ├── ecr/         # Container Registry
│   │       ├── ecs-cluster/ # ECS Cluster
│   │       ├── ecs-service/ # ECS Services
│   │       ├── network/     # Security Groups
│   │       ├── redis/       # ElastiCache Redis
│   │       └── sqs/         # Message Queue
│   └── test-collector/      # Local collector for testing
└── testing/                 # Performance and E2E test scipts and results
└── img/                     # images of logo, architecture, and demo
```