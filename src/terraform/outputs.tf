output "ecs_cluster_name" {
  description = "Name of the created ECS cluster"
  value       = module.ecs.cluster_name
}

output "ecs_collector_service_name" {
  description = "Name of the running collector ECS service"
  value       = module.ecs.collector_service_name
}

output "ecs_aggregator_service_name" {
  description = "Name of the running aggregator ECS service"
  value       = module.ecs.aggregator_service_name
}

output "ecs_dashboard_service_name" {
  description = "Name of the running dashboard ECS service"
  value       = module.ecs.dashboard_service_name
}

output "alb_dns_name" {
  description = "DNS of the Application Load Balancer"
  value = module.lb.aggregator_alb_dns
}