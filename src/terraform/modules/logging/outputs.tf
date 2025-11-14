output "collector_log_group_name" {
  description = "The CloudWatch log group name for collector"
  value       = aws_cloudwatch_log_group.collector.name
}

output "aggregator_log_group_name" {
  description = "The CloudWatch log group name for aggregator"
  value       = aws_cloudwatch_log_group.aggregator.name
}

output "dashboard_log_group_name" {
  description = "The CloudWatch log group name for dashboard"
  value       = aws_cloudwatch_log_group.dashboard.name
}

output "redis_log_group_name" {
  description = "The CloudWatch log group name for redis"
  value       = aws_cloudwatch_log_group.redis.name
}