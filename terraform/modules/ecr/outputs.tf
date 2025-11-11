output "collector_repository_url" {
  description = "Full URL of the collector ECR repository"
  value       = aws_ecr_repository.collector.repository_url
}

output "aggregator_repository_url" {
  description = "Full URL of the aggregator ECR repository"
  value       = aws_ecr_repository.aggregator.repository_url
}

output "dashboard_repository_url" {
  description = "Full URL of the collector ECR repository"
  value       = aws_ecr_repository.dashboard.repository_url
}
