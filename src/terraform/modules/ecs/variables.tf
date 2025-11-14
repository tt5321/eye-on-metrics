variable "cluster_name" {
  type        = string
  description = "Cluster name"
}

variable "collector_service_name" {
  type        = string
  description = "Base name for collector ECS resources"
}

variable "aggregator_service_name" {
  type        = string
  description = "Base name for aggregator ECS resources"
}

variable "dashboard_service_name" {
  type        = string
  description = "Base name for dashboard ECS resources"
}

variable "aggregator_listener_id" {
  type        = string
  description = "Aggregator listener ID"
}

variable "collector_image" {
  type        = string
  description = "Collector ECR image URI (with tag)"
}

variable "aggregator_image" {
  type        = string
  description = "Aggregator ECR image URI (with tag)"
}

variable "dashboard_image" {
  type        = string
  description = "Dashboard ECR image URI (with tag)"
}

variable "aggregator_container_port" {
  type        = number
  description = "Port your aggregator listens on"
}

variable "dashboard_container_port" {
  type        = number
  description = "Port your dashboard listens on"
}

variable "collector_log_group_name" {
  type        = string
  description = "CloudWatch log group name for splitter"
}

variable "aggregator_log_group_name" {
  type        = string
  description = "CloudWatch log group name for mapper"
}

variable "dashboard_log_group_name" {
  type        = string
  description = "CloudWatch log group name for reducer"
}

variable "redis_log_group_name" {
  type        = string
  description = "CloudWatch log group name for reducer"
}

variable "collector_ecs_count" {
  type        = number
  default     = 1
  description = "Desired Fargate splitter task count"
}

variable "aggregator_ecs_count" {
  type        = number
  default     = 1
  description = "Desired Fargate splitter task count"
}

variable "dashboard_ecs_count" {
  type        = number
  default     = 1
  description = "Desired Fargate splitter task count"
}

variable "aggregator_alb_dns" { 
  type        = string
  description = "DNS of aggregator load balancer"
}

variable "collect_interval" { 
  type        = string
  default     = "1"
  description = "Collect time interval for collector"
}

variable "batch_size" { 
  type        = string
  default     = "5"
  description = "Batch size for collector"
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets for FARGATE tasks"
}

variable "collector_security_group_ids" {
  type        = list(string)
  description = "SGs for aggregator FARGATE tasks"
}

variable "aggregator_security_group_ids" {
  type        = list(string)
  description = "SGs for aggregator FARGATE tasks"
}

variable "dashboard_security_group_ids" {
  type        = list(string)
  description = "SGs for dashboard_FARGATE tasks"
}

variable "aggregator_tg_arn" {
  type        = string
  description = "ALB target group arn"
}

variable "execution_role_arn" {
  type        = string
  description = "ECS Task Execution Role ARN"
}

variable "task_role_arn" {
  type        = string
  description = "IAM Role ARN for app permissions"
}

variable "region" {
  type        = string
  description = "AWS region (for awslogs driver)"
}

variable "cpu" {
  type        = string
  default     = "256"
  description = "vCPU units"
}

variable "memory" {
  type        = string
  default     = "512"
  description = "Memory (MiB)"
}
