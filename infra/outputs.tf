output "ecr_repository_url" {
  description = "URL del repositorio ECR"
  value       = module.ecr.repository_url
}

output "cluster_name" {
  description = "Nombre del cluster EKS"
  value       = module.eks.cluster_name
}

output "postgres_endpoint" {
  description = "Endpoint de RDS PostgreSQL"
  value       = module.rds.endpoint
}

output "ecr_security_lambda_name" {
  description = "Nombre de la Lambda de monitoreo continuo en ECR"
  value       = module.ecr_security.lambda_function_name
}

output "security_alerts_sns_topic" {
  description = "ARN del tópico SNS para alertas de vulnerabilidades"
  value       = module.ecr_security.sns_topic_arn
}

output "grafana_tg_arn" {
  value = var.enable_grafana ? aws_lb_target_group.grafana[0].arn : null
}

output "grafana_base_url" {
  value = var.enable_grafana ? "http://${data.aws_lb.tero_alb[0].dns_name}" : null
}