# Fetch the default VPC
data "aws_vpc" "default" {
  default = true
}

# List all subnets in that VPC
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# Create a security group to allow HTTP to each of your service
resource "aws_security_group" "service" {
  for_each = var.services

  name        = "${var.project_name}-${each.key}-sg"
  description = "Security group for ${each.key}"
  vpc_id      = data.aws_vpc.default.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  dynamic "ingress" {
    for_each = lookup(each.value, "container_port", 0) > 0 ? [1] : []
    content {
      from_port       = each.value.container_port
      to_port         = each.value.container_port
      protocol        = "tcp"
      security_groups = lookup(each.value, "has_alb", false) ? [aws_security_group.alb[each.key].id] : []
      cidr_blocks     = lookup(each.value, "has_alb", false) ? [] : ["0.0.0.0/0"]
    }
  }
}

# Create a security group to each alb
resource "aws_security_group" "alb" {
  for_each = { for name, config in var.services : name => config if lookup(config, "has_alb", false) }

  name        = "${var.project_name}-${each.key}-alb-sg"
  description = "ALB security group for ${each.key}"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = each.value.container_port
    to_port     = each.value.container_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# security group for redis
resource "aws_security_group" "redis" {
  name        = "${var.project_name}-redis-sg"
  description = "Security group for Redis"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [aws_security_group.service["aggregator"].id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}