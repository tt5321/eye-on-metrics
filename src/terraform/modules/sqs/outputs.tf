output "queue_url" {
  value = aws_sqs_queue.metrics.url
}

output "queue_arn" {
  value = aws_sqs_queue.metrics.arn
}