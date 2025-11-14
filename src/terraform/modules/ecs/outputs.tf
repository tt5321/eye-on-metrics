output "cluster_name" {
  description = "ECS cluster name"
  value       = aws_ecs_cluster.this.name
}

output "collector_service_name" {
  description = "Collector ECS service name"
  value       = aws_ecs_service.collector.name
}

output "aggregator_service_name" {
  description = "Aggregator ECS service name"
  value       = aws_ecs_service.aggregator.name
}

output "dashboard_service_name" {
  description = "Dashboard ECS service name"
  value       = aws_ecs_service.dashboard.name
}