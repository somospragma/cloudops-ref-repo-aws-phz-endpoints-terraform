######################################################################
# PC-IAC-026: Configuración declarativa sin IDs hardcodeados
# PC-IAC-016: No se incluyen secretos ni datos sensibles
# Los campos que necesitan IDs dinámicos usan "" o []
# Los IDs (vpc_id, endpoint_dns_name, etc.) se inyectan en locals.tf
######################################################################

#######################################
# Gobernanza
#######################################
client      = "pragma"
project     = "sopp"
environment = "prod"

#######################################
# VPC de Shared Services
# Se llenará automáticamente desde data source en locals.tf
#######################################
shared_vpc_id = "" # Se inyecta desde data.aws_vpc.shared.id en locals.tf

#######################################
# Configuración de PHZ
# endpoint_dns_name y endpoint_hosted_zone_id se inyectan en locals.tf
# desde module.vpc_endpoints.vpc_endpoint_dns_entries (output del vpc-endpoint)
#######################################
phz_config = {
  "ssm" = {
    domain_name             = "ssm.us-east-1.amazonaws.com"
    endpoint_dns_name       = "" # inyectado en locals.tf
    endpoint_hosted_zone_id = "" # inyectado en locals.tf
    record_name             = ""
    additional_tags = {
      service = "ssm"
    }
  }
  "ssmmessages" = {
    domain_name             = "ssmmessages.us-east-1.amazonaws.com"
    endpoint_dns_name       = ""
    endpoint_hosted_zone_id = ""
    record_name             = ""
    additional_tags         = {}
  }
  "ecr-api" = {
    domain_name             = "api.ecr.us-east-1.amazonaws.com"
    endpoint_dns_name       = ""
    endpoint_hosted_zone_id = ""
    record_name             = ""
    additional_tags         = {}
  }
  "ecr-dkr" = {
    domain_name             = "dkr.ecr.us-east-1.amazonaws.com"
    endpoint_dns_name       = ""
    endpoint_hosted_zone_id = ""
    record_name             = "*" # Wildcard obligatorio para ecr-dkr
    additional_tags         = {}
  }
}

#######################################
# VPCs Spoke — IDs se obtienen por data source en locals.tf
#######################################
phz_spoke_vpcs = {
  "sopp-ficohsa-prod-01" = {
    vpc_id = "" # inyectado en locals.tf desde data source por tag
    region = "us-east-1"
  }
}
