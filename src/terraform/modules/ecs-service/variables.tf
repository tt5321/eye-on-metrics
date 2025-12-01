variable "project_name" {
  type = string
}

variable "service_name" {
  type = string
}

variable "service_config" {
  type = any
}

variable "cluster_id" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "image" {
  type = string
}

variable "log_group_name" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "security_group_ids" {
  type = list(string)
}

variable "execution_role_arn" {
  type = string
}

variable "task_role_arn" {
  type = string
}

variable "region" {
  type = string
}

variable "target_group_arn" {
  type    = string
  default = null
}

variable "listener_id" {
  type    = string
  default = null
}

variable "environment" {
  type    = map(string)
  default = {}
}