variable "project_name" {
  type = string
}

variable "sqs_queue_url" {
  type        = string
  description = "SQS queue URL"
}

variable "sqs_queue_arn" {
  type        = string
  description = "SQS queue ARN"
}

variable "execution_role_arn" {
  type        = string
  description = "IAM role ARN for API Gateway"
}