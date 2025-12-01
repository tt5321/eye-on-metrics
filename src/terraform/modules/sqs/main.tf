resource "aws_sqs_queue" "metrics" {
  name                       = "${var.project_name}-metrics-queue"
  visibility_timeout_seconds = 30
  message_retention_seconds  = 3600
  receive_wait_time_seconds  = 20
}