output "endpoint" {
  description = "Dirección y puerto de la instancia PostgreSQL"
  value       = aws_db_instance.postgres.endpoint
}