variable "project_name" {
  type = string
}

variable "service_names" {
  type = list(string)
}

variable "retention_in_days" {
  type    = number
  default = 7
}