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
