# CloudWatch Log Group for your ECS containers
resource "aws_cloudwatch_log_group" "collector" {
  name              = "/ecs/${var.collector_service_name}"
  retention_in_days = var.retention_in_days
}

resource "aws_cloudwatch_log_group" "aggregator" {
  name              = "/ecs/${var.aggregator_service_name}"
  retention_in_days = var.retention_in_days
}


resource "aws_cloudwatch_log_group" "dashboard" {
  name              = "/ecs/${var.dashboard_service_name}"
  retention_in_days = var.retention_in_days
}

resource "aws_cloudwatch_log_group" "redis" {
  name              = "/ecs/${var.redis_service_name}"
  retention_in_days = var.retention_in_days
}