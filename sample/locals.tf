######################################################################
# PC-IAC-009: Inyección dinámica de IDs — patrón ternario con length()
# PC-IAC-012: Único bloque locals, orden jerárquico
# PC-IAC-021: Configuración compleja via locals antes de invocar módulo
# PC-IAC-025: Nomenclatura final construida en el Root
# PC-IAC-026: Transformaciones AQUÍ, nunca en sample/main.tf
######################################################################

locals {
  ##################################################################
  # Prefijo de gobernanza (PC-IAC-025)
  ##################################################################
  governance_prefix = "${var.client}-${var.project}-${var.environment}"

  ##################################################################
  # VPC ID de Shared Services
  # Inyectar desde data source si shared_vpc_id está vacío
  # PC-IAC-009: Patrón ternario con length()
  ##################################################################
  resolved_shared_vpc_id = length(var.shared_vpc_id) > 0 ? var.shared_vpc_id : data.aws_vpc.shared.id

  ##################################################################
  # Mapa de dns_entries de endpoints por key
  # En el Hub real, esto viene de:
  #   module.vpc_endpoints.vpc_endpoint_dns_entries["ssm"][0]
  # En este ejemplo de sample/, lo obtenemos via data sources
  # PC-IAC-009: try() para acceso seguro a atributos anidados
  ##################################################################
  endpoint_dns_entries = {
    "ssm" = {
      dns_name       = try(data.aws_vpc_endpoint.ssm.dns_entry[0]["dns_name"], "")
      hosted_zone_id = try(data.aws_vpc_endpoint.ssm.dns_entry[0]["hosted_zone_id"], "")
    }
    "ssmmessages" = {
      dns_name       = try(data.aws_vpc_endpoint.ssmmessages.dns_entry[0]["dns_name"], "")
      hosted_zone_id = try(data.aws_vpc_endpoint.ssmmessages.dns_entry[0]["hosted_zone_id"], "")
    }
    "ecr-api" = {
      dns_name       = try(data.aws_vpc_endpoint.ecr_api.dns_entry[0]["dns_name"], "")
      hosted_zone_id = try(data.aws_vpc_endpoint.ecr_api.dns_entry[0]["hosted_zone_id"], "")
    }
    "ecr-dkr" = {
      dns_name       = try(data.aws_vpc_endpoint.ecr_dkr.dns_entry[0]["dns_name"], "")
      hosted_zone_id = try(data.aws_vpc_endpoint.ecr_dkr.dns_entry[0]["hosted_zone_id"], "")
    }
  }

  ##################################################################
  # phz_config transformado
  # Inyecta endpoint_dns_name y endpoint_hosted_zone_id si están vacíos
  # PC-IAC-009: Merge con ternario + length()
  ##################################################################
  phz_config_transformed = {
    for key, config in var.phz_config : key => merge(config, {
      endpoint_dns_name = length(config.endpoint_dns_name) > 0 ? config.endpoint_dns_name : try(local.endpoint_dns_entries[key].dns_name, "")
      endpoint_hosted_zone_id = length(config.endpoint_hosted_zone_id) > 0 ? config.endpoint_hosted_zone_id : try(local.endpoint_dns_entries[key].hosted_zone_id, "")
    })
  }

  ##################################################################
  # phz_spoke_vpcs transformado
  # Inyecta vpc_id desde data source si está vacío
  # PC-IAC-009: Patrón ternario con length()
  ##################################################################
  phz_spoke_vpcs_transformed = {
    for key, config in var.phz_spoke_vpcs : key => merge(config, {
      vpc_id = length(config.vpc_id) > 0 ? config.vpc_id : (
        key == "sopp-ficohsa-prod-01" ? data.aws_vpc.spoke_ficohsa.id : config.vpc_id
      )
    })
  }
}
