variable "cluster_name" {
  description = "Nombre del cluster EKS"
  type        = string
}

variable "cluster_role_arn" {
  description = "ARN del IAM role del control plane"
  type        = string
}

variable "kubernetes_version" {
  description = "Versión de Kubernetes"
  type        = string
}

variable "subnet_ids" {
  description = "Subnets del cluster y de los nodos"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Subnets privadas asociadas al perfil de fargate"
  type        = list(string)
}

variable "node_role_arn" {
  description = "ARN del rol IAM para los nodos EC2 de EKS"
  type        = string
}