# Create (or ensure) an ECR repo exists
resource "aws_ecr_repository" "collector" {
  name = var.repository_collector_name
  # You can add lifecycle_policy, scan_on_push, etc., here
}

resource "aws_ecr_repository" "aggregator" {
  name = var.repository_aggregator_name
  # You can add lifecycle_policy, scan_on_push, etc., here
}

resource "aws_ecr_repository" "dashboard" {
  name = var.repository_dashboard_name
  # You can add lifecycle_policy, scan_on_push, etc., here
}
