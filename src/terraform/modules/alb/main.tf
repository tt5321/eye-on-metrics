resource "aws_lb" "alb" {
  for_each = var.services

  name               = "${var.project_name}-${each.key}-alb"
  load_balancer_type = "application"
  subnets            = var.subnet_ids
  security_groups    = [var.alb_security_group_ids[each.key]]
}

resource "aws_lb_target_group" "tg" {
  for_each = var.services

  name        = "${var.project_name}-${each.key}-tg"
  port        = each.value.container_port
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  health_check {
    path                = each.value.health_check_path
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

resource "aws_lb_listener" "listener" {
  for_each = var.services

  load_balancer_arn = aws_lb.alb[each.key].arn
  port              = each.value.container_port
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tg[each.key].arn
  }
}