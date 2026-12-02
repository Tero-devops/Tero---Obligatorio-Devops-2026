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