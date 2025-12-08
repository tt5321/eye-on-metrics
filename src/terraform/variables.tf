variable "aws_region" {
  type    = string
  default = "us-west-2"
}

variable "project_name" {
  type    = string
  default = "eye-on-metrics"
}

variable "log_retention_days" {
  type    = number
  default = 7
}

variable "redis_node_type" {
  type    = string
  default = "cache.t3.micro"
}

# Service Configuration
variable "services" {
  default = {
    collector = {
      cpu           = 256
      memory        = 512
      desired_count = 1
    }
    aggregator = {
      container_port    = 8080
      cpu               = 256
      memory            = 512
      desired_count     = 1
      min_count         = 1
      max_count         = 10
      health_check_path = "/health"
      has_alb           = true
      enable_autoscale  = true
    }
    dashboard = {
      container_port    = 80
      cpu               = 256
      memory            = 512
      desired_count     = 1
      min_count         = 1
      max_count         = 5
      health_check_path = "/"
      has_alb           = true
      enable_autoscale  = true
    }
  }
}

# Collector configuration
variable "collect_interval" {
  type    = string
  default = "1"
}

variable "batch_size" {
  type    = string
  default = "5"
}

# Aggregator Configuration
variable "aggregator_get_metric_limit" {
  type    = string
  default = "50"
}

variable "aggregator_worker_per_instance" {
  type    = string
  default = "3"
}

# Redis Configuration
variable "redis_num_node_groups" {
  type    = number
  default = 1
}

variable "redis_replicas_per_node_group" {
  type    = number
  default = 1
}