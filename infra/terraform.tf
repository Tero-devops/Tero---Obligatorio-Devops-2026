terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    #Para poder crear ALB_Controller
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.16"
    }
  }

  backend "s3" {
    bucket  = "tero-bucket-2026-pablo"
    key     = "tero/dev/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
  }
}
