variable "cluster_name" {
  description = "Nombre del cluster EKS"
  type        = string
}

variable "cluster_role_arn" {
  description = "ARN del IAM role del control plane y de ejecución de pods Fargate"
  type        = string
}

variable "kubernetes_version" {
  description = "Versión de Kubernetes"
  type        = string
}

variable "subnet_ids" {
  description = "Subnets del control plane del cluster"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Subnets privadas asociadas a los perfiles de Fargate"
  type        = list(string)
}

variable "app_name" {
  type    = string
  default = "tero"
}