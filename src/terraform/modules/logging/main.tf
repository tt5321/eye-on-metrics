# CloudWatch Log Group for your ECS containers
resource "aws_cloudwatch_log_group" "logs" {
  for_each          = toset(var.service_names)
  name              = "/ecs/${var.project_name}-${each.value}"
  retention_in_days = var.retention_in_days
}