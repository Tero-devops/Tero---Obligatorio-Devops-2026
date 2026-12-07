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
    #The archive provider exposes resources to manage archive files.
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }

  backend "s3" {
    bucket  = "tero-bucket-2026-pablo"
    key     = "tero/dev/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
  }
}
