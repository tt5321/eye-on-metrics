output "vpc_id" {
  value = data.aws_vpc.default.id
}

output "subnet_ids" {
  description = "IDs of the default VPC subnets"
  value       = data.aws_subnets.default.ids
}

output "alb_security_group_id" {
  description = "Security group ID for ALB"
  value       = aws_security_group.aggregator_alb_sg.id
}

output "collector_security_group_id" {
  description = "Security group ID for ECS"
  value       = aws_security_group.collector.id
}

output "aggregator_security_group_id" {
  description = "Security group ID for ECS"
  value       = aws_security_group.aggregator.id
}

output "dashboard_security_group_id" {
  description = "Security group ID for ECS"
  value       = aws_security_group.dashboard.id
}
