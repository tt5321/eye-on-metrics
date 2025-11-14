# Region to deploy into
variable "aws_region" {
  type    = string
  default = "us-west-2"
}

# ECR & ECS settings
variable "ecs_cluster_name" {
  type    = string
  default = "eye-on-metrics"
}
variable "repository_collector_name" {
  type    = string
  default = "metrics-collector-repo"
}

variable "repository_aggregator_name" {
  type    = string
  default = "metrics-aggregator-repo"
}

variable "repository_dashboard_name" {
  type    = string
  default = "metrics-dashboard-repo"
}

variable "collector_service_name" {
  type    = string
  default = "metrics-collector"
}

variable "aggregator_service_name" {
  type    = string
  default = "metrics-aggregator"
}

variable "dashboard_service_name" {
  type    = string
  default = "metrics-dashboard"
}

variable "aggregator_container_port" {
  type    = number
  default = 8080
}

variable "dashboard_container_port" {
  type    = number
  default = 80
}

variable "collector_ecs_count" {
  type    = number
  default = 1
}

variable "aggregator_ecs_count" {
  type    = number
  default = 1
}

variable "dashboard_ecs_count" {
  type    = number
  default = 1
}

# How long to keep logs
variable "log_retention_days" {
  type    = number
  default = 7
}

variable "file_path" {
  description = "Local path to the file to upload"
  type        = string
  default     = "../mapreduce-count-words/shakespeare-hamlet.txt"
}

variable "file_key" {
  description = "S3 key for the uploaded file (optional)"
  type        = string
  default     = "shakespeare-hamlet"
}