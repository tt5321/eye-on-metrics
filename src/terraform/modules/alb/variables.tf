variable "project_name" {
  type = string
}

variable "vpc_id" {
  type        = string
  description = "VPC for FARGATE tasks"
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets for FARGATE tasks"
}

variable "services" {
  type = any
}

variable "alb_security_group_ids" {
  type = map(string)
}
