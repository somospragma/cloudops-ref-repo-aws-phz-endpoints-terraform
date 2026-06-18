######################################################################
# PC-IAC-005: Provider con alias = "principal" y assume_role
# PC-IAC-004: default_tags para tags transversales
# PC-IAC-008: Sin backend en módulos de referencia (sample/ es local)
######################################################################

provider "aws" {
  alias  = "principal"
  region = "us-east-1"

  assume_role {
    role_arn = var.deploy_role_arn
  }

  default_tags {
    tags = {
      client      = var.client
      project     = var.project
      environment = var.environment
      owner       = "cloudops"
      provisioned = "terraform"
      managed-by  = "cloudops-ref-repo-aws-phz-endpoints-terraform"
    }
  }
}

variable "deploy_role_arn" {
  description = "ARN del rol IAM para despliegue en la cuenta Hub"
  type        = string
  default     = ""
}

terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0.0"
    }
  }
  # Sin backend — el estado es local para el ejemplo (PC-IAC-008)
}
