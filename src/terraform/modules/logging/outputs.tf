output "log_group_names" {
  value = { for name, lg in aws_cloudwatch_log_group.logs : name => lg.name }
}