variable "cluster_name" {
  description = "Nombre del clúster EKS"
  type        = string
}

variable "aws_region" {
  description = "Región de AWS"
  type        = string
}

variable "vpc_id" {
  description = "ID de la VPC del clúster"
  type        = string
}

variable "chart_version" {
  description = "Versión del chart aws-load-balancer-controller"
  type        = string
  default     = "3.7.0"
}

variable "credentials_secret_name" {
  description = "Secret en kube-system con AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY y AWS_SESSION_TOKEN"
  type        = string
  default     = "aws-lab-credentials"
}
