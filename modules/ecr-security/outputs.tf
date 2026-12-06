output "lambda_function_name" {
  description = "Nombre de la función Lambda de monitoreo de seguridad en ECR"
  value       = aws_lambda_function.ecr_monitor.function_name
}

output "lambda_function_arn" {
  description = "ARN de la función Lambda de monitoreo de seguridad en ECR"
  value       = aws_lambda_function.ecr_monitor.arn
}

output "sns_topic_arn" {
  description = "ARN del tópico SNS de alertas de seguridad"
  value       = aws_sns_topic.security_alerts.arn
}
