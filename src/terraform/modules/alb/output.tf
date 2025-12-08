output "alb_dns_names" {
  value = { for name, alb in aws_lb.alb : name => alb.dns_name }
}

output "target_group_arns" {
  value = { for name, tg in aws_lb_target_group.tg : name => tg.arn }
}

output "listener_ids" {
  value = { for name, l in aws_lb_listener.listener : name => l.id }
}