#Se levanta cluster de eks
resource "aws_eks_cluster" "eks-cluster" {
  name     = var.cluster_name
  role_arn = var.cluster_role_arn
  version  = var.kubernetes_version

  vpc_config {
    subnet_ids = var.subnet_ids
  }

  tags = {
    Name = var.cluster_name
  }
}

#Se declara perfil de fargate asociado a las subnets privadas
resource "aws_eks_fargate_profile" "fargate" {
  cluster_name           = aws_eks_cluster.eks-cluster.name
  fargate_profile_name   = "${var.cluster_name}-fargate"
  pod_execution_role_arn = var.cluster_role_arn
  subnet_ids             = var.private_subnet_ids

  selector {
    namespace = "tero" # Cambia al namespace donde desplegarás tus microservicios
  }

  tags = {
    Name = "${var.cluster_name}-tero"
  }

  depends_on = [
    aws_eks_cluster.eks-cluster
  ]
}