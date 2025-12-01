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
    Record the "api_gateway_url", "dashboard_url"
2. Access the Dashboard
    Open a web browser and go to:
    ```
    http://<dashboard_url>/dashboard.html
    ```

## Add Another Local Collector
1. Go to the test-collector directory
    ```
    cd src/test-collector/
    ```
2. Update environment variables
    Edit the .env file and set: 
    ```
    API_GATEWAY_URL="<GATEWAY_URL>"
    ```
    Replace "<GATEWAY_URL>" with the "api_gateway_url"
3. Run the collector locally
    ```
    go run main.go
    ```