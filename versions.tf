######################################################################
# PC-IAC-005: Alias consumidor aws.project obligatorio
# PC-IAC-006: Versiones y pinning de providers
######################################################################

terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source                = "hashicorp/aws"
      version               = ">= 5.0.0"
      configuration_aliases = [aws.project] # PC-IAC-005: Alias consumidor obligatorio
    }
  }
}
