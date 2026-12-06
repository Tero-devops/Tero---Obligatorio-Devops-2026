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

# Perfil de Fargate para los componentes del sistema (CoreDNS y ALB Controller).
# Sin nodos EC2, todo lo que corre en kube-system tiene que ir a Fargate.
resource "aws_eks_fargate_profile" "kube_system" {
  cluster_name           = aws_eks_cluster.eks-cluster.name
  fargate_profile_name   = "${var.cluster_name}-kube-system"
  pod_execution_role_arn = var.cluster_role_arn
  subnet_ids             = var.private_subnet_ids

  selector {
    namespace = "kube-system"
  }

  tags = {
    Name = "${var.cluster_name}-kube-system"
  }

  # EKS no permite crear/borrar dos perfiles de Fargate en paralelo
  depends_on = [aws_eks_fargate_profile.fargate]
}

# CoreDNS como addon administrado, configurado para correr en Fargate
# (por defecto queda anotado para EC2 y sus pods quedan en Pending).
resource "aws_eks_addon" "coredns" {
  cluster_name                = aws_eks_cluster.eks-cluster.name
  addon_name                  = "coredns"
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  configuration_values = jsonencode({
    computeType = "Fargate"
  })

  depends_on = [aws_eks_fargate_profile.kube_system]
}

resource "aws_eks_fargate_profile" "observability" {
  cluster_name           = module.eks.cluster_name
  fargate_profile_name   = "${var.app_name}-observability-fargate"
  pod_execution_role_arn = data.aws_iam_role.labrole.arn
  subnet_ids             = module.networking.private_subnet_ids

  selector {
    namespace = "observability"
  }

  depends_on = [module.eks]
}