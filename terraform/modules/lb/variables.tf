variable "aggregator_service_name" {
  type        = string
  description = "Base name for aggregator ECS resources"
}

variable "vpc_id" {
  type        = string
  description = "VPC for FARGATE tasks"
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets for FARGATE tasks"
}

variable "alb_security_group_ids" {
  type        = list(string)
  description = "SGs for ALB"
}

variable "aggregator_container_port" {
  type        = number
  description = "Port your aggregator listens on"
}