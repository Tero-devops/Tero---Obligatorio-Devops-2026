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

# Configuración de metadatos del nodo EC2.
# La demo usa IMDS para que el controlador obtenga credenciales.
resource "aws_launch_template" "controller" {
  name_prefix = "${var.cluster_name}-controller-"

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }
}

# Nodo EC2 para componentes como el ALB Controller.
resource "aws_eks_node_group" "controller" {
  cluster_name    = aws_eks_cluster.eks-cluster.name
  node_group_name = "${var.cluster_name}-controller"
  node_role_arn   = var.node_role_arn
  subnet_ids      = var.subnet_ids

  instance_types = ["t3.medium"]

  scaling_config {
    desired_size = 1
    min_size     = 1
    max_size     = 1
  }

  # Usaremos esta etiqueta al instalar el controlador.
  labels = {
    workload = "controller"
  }

  launch_template {
    id      = aws_launch_template.controller.id
    version = aws_launch_template.controller.latest_version
  }
}