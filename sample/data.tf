######################################################################
# PC-IAC-011: Data Sources en el Root del ejemplo
# PC-IAC-017: Búsqueda por nomenclatura estándar (tags)
# PC-IAC-026: Data sources para inyectar IDs dinámicos en locals.tf
######################################################################

# Shared Services VPC — donde residen los VPC Endpoints centralizados
data "aws_vpc" "shared" {
  provider = aws.principal

  filter {
    name   = "tag:Name"
    values = ["${var.client}-${var.project}-${var.environment}-shared-vpc"]
  }
}

# VPC del spoke ficohsa — para autorización cross-account
# En producción real, cada spoke tendría su data source correspondiente
data "aws_vpc" "spoke_ficohsa" {
  provider = aws.principal

  filter {
    name   = "tag:Name"
    values = ["${var.client}-${var.project}-${var.environment}-vpc"]
  }

  # Buscar por tags adicionales del spoke si es necesario
  filter {
    name   = "tag:country"
    values = ["honduras"]
  }
}

# VPC Endpoint SSM — para obtener dns_entry dinámicamente
# En producción el Root Hub obtiene estos valores de:
#   module.vpc_endpoints.vpc_endpoint_dns_entries["ssm"][0].dns_name
#   module.vpc_endpoints.vpc_endpoint_dns_entries["ssm"][0].hosted_zone_id
# Este data source es un ejemplo alternativo usando el ID del endpoint
data "aws_vpc_endpoint" "ssm" {
  provider = aws.principal

  filter {
    name   = "tag:Name"
    values = ["${var.client}-${var.project}-${var.environment}-vpce-ssm"]
  }
}

data "aws_vpc_endpoint" "ssmmessages" {
  provider = aws.principal

  filter {
    name   = "tag:Name"
    values = ["${var.client}-${var.project}-${var.environment}-vpce-ssmmessages"]
  }
}

data "aws_vpc_endpoint" "ecr_api" {
  provider = aws.principal

  filter {
    name   = "tag:Name"
    values = ["${var.client}-${var.project}-${var.environment}-vpce-ecr-api"]
  }
}

data "aws_vpc_endpoint" "ecr_dkr" {
  provider = aws.principal

  filter {
    name   = "tag:Name"
    values = ["${var.client}-${var.project}-${var.environment}-vpce-ecr-dkr"]
  }
}
