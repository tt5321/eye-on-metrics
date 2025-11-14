output "aggregator_alb_dns" {
  description = "DNS of aggregator load balancer"
  value       = aws_lb.aggregator_alb.dns_name
}

output "aggregator_tg_arn" {
  description = "Aggregator target group arn"
  value       = aws_lb_target_group.aggregator_tg.arn
}

output "aggregator_listener_id" {
  description = "Aggregator listener ID"
  value = aws_lb_listener.aggregator_listener.id
}