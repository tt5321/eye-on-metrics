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

# Create a security group to allow HTTP to your container port
resource "aws_security_group" "collector" {
  name        = "${var.collector_service_name}-sg"
  description = "Collector SG - only allow access to aggregator"
  vpc_id      = data.aws_vpc.default.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = []   # disalow any incoming traffic
  }
}

resource "aws_security_group" "aggregator_alb_sg" {
  name   = "${var.aggregator_service_name}-alb-sg"
  vpc_id = data.aws_vpc.default.id

  ingress {
    from_port   = var.aggregator_container_port
    to_port     = var.aggregator_container_port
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

resource "aws_security_group" "aggregator" {
  name        = "${var.aggregator_service_name}-sg"
  description = "Allow inbound on ${var.aggregator_container_port}"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = var.aggregator_container_port
    to_port     = var.aggregator_container_port
    protocol    = "tcp"
    security_groups = [aws_security_group.aggregator_alb_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound"
  }
}

resource "aws_security_group" "dashboard" {
  name        = "${var.dashboard_service_name}-sg"
  description = "Allow inbound on ${var.dashboard_container_port}"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = var.dashboard_container_port
    to_port     = var.dashboard_container_port
    protocol    = "tcp"
    cidr_blocks = var.cidr_blocks
    description = "Allow HTTP traffic"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound"
  }
}