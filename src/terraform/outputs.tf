output "api_gateway_url" {
  description = "API Gateway endpoint for collectors"
  value       = module.api_gateway.api_endpoint
}

output "dashboard_url" {
  description = "Dashboard URL"
  value       = "http://${module.alb.alb_dns_names["dashboard"]}"
}

# output "aggregator_url" {
#   description = "Aggregator ALB URL"
#   value       = "http://${module.alb.alb_dns_names["aggregator"]}:${var.services["aggregator"].container_port}"
# }

output "redis_endpoint" {
  description = "Redis cluster endpoint"
  value       = module.redis.endpoint
}

output "sqs_queue_url" {
  description = "SQS queue URL"
  value       = module.sqs.queue_url
}

output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = module.ecs_cluster.cluster_name
}