# Application Load Balancer
resource "aws_lb" "aggregator_alb" {
  name               = "${var.aggregator_service_name}-alb"
  load_balancer_type = "application"
  subnets            = var.subnet_ids
  security_groups    = var.alb_security_group_ids
}

# Target Group for aggregator
resource "aws_lb_target_group" "aggregator_tg" {
  name     = "${var.aggregator_service_name}-tg"
  port     = var.aggregator_container_port
  protocol = "HTTP"
  target_type = "ip" 
  vpc_id   = var.vpc_id

  health_check {
    path                = "/health"
    interval            = 30
    healthy_threshold   = 2
  }
}

# Listener
resource "aws_lb_listener" "aggregator_listener" {
  load_balancer_arn = aws_lb.aggregator_alb.arn
  port              = var.aggregator_container_port
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.aggregator_tg.arn
  }
}
