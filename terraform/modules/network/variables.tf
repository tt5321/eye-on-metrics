variable "collector_service_name" {
  description = "Base name for SG"
  type        = string
}

variable "aggregator_service_name" {
  description = "Base name for SG"
  type        = string
}
variable "aggregator_container_port" {
  description = "Port to expose on the SG"
  type        = number
}

variable "dashboard_service_name" {
  description = "Base name for SG"
  type        = string
}

variable "dashboard_container_port" {
  description = "Port to expose on the SG"
  type        = number
}

variable "cidr_blocks" {
  description = "Which CIDRs can reach the service"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
