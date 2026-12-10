output "url" {
  description = "Where the app is reachable."
  value       = local.url
}

output "app_security_group_id" {
  value = aws_security_group.app.id
}

output "alb_arn_suffix" {
  description = "For CloudWatch alarms on the load balancer."
  value       = aws_lb.this.arn_suffix
}

output "target_group_arn_suffix" {
  description = "For CloudWatch alarms on the target group."
  value       = aws_lb_target_group.app.arn_suffix
}

output "cluster_name" {
  value = aws_ecs_cluster.this.name
}

output "service_name" {
  value = aws_ecs_service.app.name
}

output "log_group_name" {
  value = aws_cloudwatch_log_group.app.name
}
