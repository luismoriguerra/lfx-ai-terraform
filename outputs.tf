# -----------------------------------------------------------------------------
# Public URL
# -----------------------------------------------------------------------------
output "app_url" {
  description = "Public URL for the AgentOS API docs"
  value       = "http://${aws_lb.main.dns_name}/docs"
}

output "alb_dns_name" {
  description = "ALB DNS name"
  value       = aws_lb.main.dns_name
}

# -----------------------------------------------------------------------------
# ECR
# -----------------------------------------------------------------------------
output "ecr_repository_url" {
  description = "ECR repository URL for docker push"
  value       = aws_ecr_repository.app.repository_url
}

# -----------------------------------------------------------------------------
# RDS
# -----------------------------------------------------------------------------
output "rds_endpoint" {
  description = "RDS instance endpoint"
  value       = aws_db_instance.main.endpoint
}

output "rds_address" {
  description = "RDS instance hostname"
  value       = aws_db_instance.main.address
}

# -----------------------------------------------------------------------------
# ECS
# -----------------------------------------------------------------------------
output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = aws_ecs_cluster.main.name
}

output "ecs_service_name" {
  description = "ECS service name"
  value       = aws_ecs_service.app.name
}

output "ecs_task_definition" {
  description = "ECS task definition family"
  value       = aws_ecs_task_definition.app.family
}

# -----------------------------------------------------------------------------
# Networking (used by migrate command)
# -----------------------------------------------------------------------------
output "private_subnets" {
  description = "Private subnet IDs (comma-separated)"
  value       = join(",", aws_subnet.private[*].id)
}

output "public_subnets" {
  description = "Public subnet IDs (comma-separated)"
  value       = join(",", aws_subnet.public[*].id)
}

output "ecs_security_group_id" {
  description = "ECS security group ID"
  value       = aws_security_group.ecs.id
}

# -----------------------------------------------------------------------------
# Logs
# -----------------------------------------------------------------------------
output "log_group_name" {
  description = "CloudWatch log group name"
  value       = aws_cloudwatch_log_group.ecs.name
}

# -----------------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------------
output "destroy_command" {
  description = "Command to tear down all resources"
  value       = "cd submodules/lfx-ai-terraform && make destroy"
}

output "logs_command" {
  description = "Command to view ECS logs"
  value       = "cd submodules/lfx-ai-terraform && make logs"
}
