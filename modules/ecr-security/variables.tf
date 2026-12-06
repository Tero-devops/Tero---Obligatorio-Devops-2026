variable "environment" {
  description = "Ambiente de despliegue (dev, test, prod)"
  type        = string
}

variable "ecr_repo_name" {
  description = "Nombre del repositorio ECR a monitorear"
  type        = string
}

variable "lambda_role_arn" {
  description = "ARN del rol IAM para ejecutar la Lambda (LabRole)"
  type        = string
}

variable "alert_email" {
  description = "Correo electrónico donde llegarán las alertas de seguridad"
  type        = string
}

variable "services" {
  description = "Lista de prefijos de microservicios dentro del repositorio ECR"
  type        = list(string)
  default     = ["admin", "cart", "catalog", "checkout", "orders", "ui"]
}
