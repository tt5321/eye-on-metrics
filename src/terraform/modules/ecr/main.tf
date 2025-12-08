resource "aws_ecr_repository" "repos" {
  for_each = toset(var.service_names)
  name     = "${var.project_name}-${each.value}"
}