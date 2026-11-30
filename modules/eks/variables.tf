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