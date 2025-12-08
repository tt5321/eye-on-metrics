output "vpc_id" {
  value = data.aws_vpc.default.id
}

output "subnet_ids" {
  value = data.aws_subnets.default.ids
}

output "service_security_group_ids" {
  value = { for name, sg in aws_security_group.service : name => sg.id }
}

output "alb_security_group_ids" {
  value = { for name, sg in aws_security_group.alb : name => sg.id }
}

output "redis_security_group_id" {
  value = aws_security_group.redis.id
}