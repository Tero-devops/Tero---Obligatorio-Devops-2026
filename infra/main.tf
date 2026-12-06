provider "aws" {
  region = var.aws_region
}

# El provider de Helm se autentica contra EKS con las mismas credenciales
# de AWS (rol voclabs del Learner Lab, admin del cluster por ser su creador).
provider "helm" {
  kubernetes {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_ca_certificate)

    exec {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.aws_region]
    }
  }
}

data "aws_iam_role" "labrole" {
  name = "LabRole"
}

module "networking" {
  source             = "../modules/networking"
  vpc_name           = var.vpc_name
  vpc_cidr_block     = var.vpc_cidr_block
  public_subnets     = var.public_subnet_cidr_blocks
  private_subnets    = var.private_subnet_cidr_blocks
  availability_zones = var.azs
  cluster_name       = var.cluster_name
}

module "eks" {
  source             = "../modules/eks"
  kubernetes_version = var.kubernetes_version
  subnet_ids         = module.networking.public_subnet_ids
  private_subnet_ids = module.networking.private_subnet_ids
  cluster_role_arn   = data.aws_iam_role.labrole.arn
  cluster_name       = var.cluster_name
  depends_on         = [module.networking]
}

module "ecr" {
  source = "../modules/ecr"
  name   = var.app_name
}

module "alb_controller" {
  source       = "../modules/alb_controller"
  cluster_name = module.eks.cluster_name
  aws_region   = var.aws_region
  vpc_id       = module.networking.vpc_id

  depends_on = [module.eks]
}

data "aws_eks_cluster" "rds_client" {
  name = module.eks.cluster_name
  # Espera a que el módulo EKS termine de crear el clúster.
  depends_on = [module.eks]
}

module "rds" {
  name                     = "tero-postgres-dev"
  source                   = "../modules/rds"
  vpc_id                   = module.networking.vpc_id
  private_subnet_ids       = module.networking.private_subnet_ids
  client_security_group_id = data.aws_eks_cluster.rds_client.vpc_config[0].cluster_security_group_id
}

module "ecr_security" {
  source          = "../modules/ecr-security"
  environment     = var.environment
  ecr_repo_name   = var.app_name
  lambda_role_arn = data.aws_iam_role.labrole.arn
  alert_email     = var.alert_email

  depends_on = [module.ecr]
}

data "aws_lb" "tero_alb" {
  count = var.enable_grafana ? 1 : 0

  tags = {
    "ingress.k8s.aws/stack" = "tero/ui-ingress"
  }
}

data "aws_lb_listener" "tero_http" {
  count = var.enable_grafana ? 1 : 0

  load_balancer_arn = data.aws_lb.tero_alb[0].arn
  port              = 80
}

resource "aws_lb_target_group" "grafana" {
  count = var.enable_grafana ? 1 : 0

  name        = "${var.app_name}-grafana-tg"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = module.networking.vpc_id
  target_type = "ip"

  health_check {
    path                = "/grafana/api/health"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

resource "aws_lb_listener_rule" "grafana" {
  count = var.enable_grafana ? 1 : 0

  listener_arn = data.aws_lb_listener.tero_http[0].arn
  priority     = 50

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.grafana[0].arn
  }

  condition {
    path_pattern {
      values = ["/grafana", "/grafana/*"]
    }
  }
}

moved {
  from = aws_lb_target_group.grafana
  to   = aws_lb_target_group.grafana[0]
}

moved {
  from = aws_lb_listener_rule.grafana
  to   = aws_lb_listener_rule.grafana[0]
}