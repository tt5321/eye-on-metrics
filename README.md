# eye-on-metrics
A scalable CPU & memory monitoring system that collects and displays metrics from multiple nodes in real time.

## Setup
1. Deploy the services using Terraform
    ```
    cd terraform/
    terraform init
    terraform apply -auto-approve
    ```
    This will create an ECS cluster and deploy one aggregator, one collector, and one dashboard task.  
    Record the "alb_dns_name"
2. Find the Dashboard’s public IP address
    Go to the AWS Management Console → ECS → Tasks, select the dashboard task, and check its public IP.
3. Access the Dashboard
    Open a web browser and go to:
    ```
    http://<DASHBOARD_PUBLIC_IP>/dashboard.html
    ```

## Add Another Local Collector
1. Go to the test-collector directory
    ```
    cd test-collector/
    ```
2. Update environment variables
    Edit the .env file and set: 
    ```
    AGGREGATOR_URL="<ALB_DNS_NAME>"
    ```
    Replace <ALB_DNS_NAME> with the aggregator’s ALB DNS name
3. Run the collector locally
    ```
    go run main.go
    ```