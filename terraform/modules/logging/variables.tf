variable "collector_service_name" {
  description = "Used to name the collector log group"
  type        = string
}

variable "aggregator_service_name" {
  description = "Used to name the aggregator log group"
  type        = string
}

variable "dashboard_service_name" {
  description = "Used to name the dashboard log group"
  type        = string
}

variable "redis_service_name" {
  description = "Used to name the redis log group"
  default     = "redis"
  type        = string
}

variable "retention_in_days" {
  description = "How long to keep logs"
  type        = number
  default     = 7
}
