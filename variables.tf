######################################################################
# PC-IAC-002: Variables Obligatorias — Gobernanza Global
# PC-IAC-009: map(object) para colecciones usadas con for_each
# PC-IAC-023: SG IDs / VPC IDs se reciben como variables de entrada
######################################################################

#######################################
# Variables de Gobernanza (Obligatorias)
#######################################

variable "client" {
  description = "Nombre del cliente asociado al módulo (ej: pragma)"
  type        = string
  validation {
    condition     = length(var.client) > 0
    error_message = "El campo 'client' no puede estar vacío."
  }
}

variable "project" {
  description = "Nombre del proyecto (ej: sopp)"
  type        = string
  validation {
    condition     = length(var.project) > 0
    error_message = "El campo 'project' no puede estar vacío."
  }
}

variable "environment" {
  description = "Entorno de despliegue: dev, qa, prod"
  type        = string
  validation {
    condition     = contains(["dev", "qa", "prod", "pdn"], var.environment)
    error_message = "El entorno debe ser uno de: dev, qa, prod, pdn."
  }
}

#######################################
# Configuración de PHZ
# PC-IAC-009: map(object) con optional()
# PC-IAC-025: El nombre (domain_name) viene construido desde el Root
#######################################

variable "phz_config" {
  description = <<-EOT
    Mapa de configuración de Private Hosted Zones para VPC Endpoints.
    Cada entrada crea:
      1. Una Private Hosted Zone asociada a la shared_vpc_id
      2. Un registro Alias tipo A apuntando al dns_name del endpoint
    
    Campos:
      - domain_name         : Dominio de la PHZ (ej: ssm.us-east-1.amazonaws.com)
      - endpoint_dns_name   : DNS name del VPC Endpoint Interface obtenido del módulo vpc-endpoint
      - endpoint_hosted_zone_id : Hosted Zone ID del endpoint (del dns_entry del módulo vpc-endpoint)
      - record_name         : Nombre del registro A. Vacío = apex. "*" = wildcard (requerido por ecr-dkr)
      - additional_tags     : Tags adicionales opcionales
  EOT
  type = map(object({
    domain_name              = string
    endpoint_dns_name        = string
    endpoint_hosted_zone_id  = string
    record_name              = optional(string, "")
    additional_tags          = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, v in var.phz_config :
      can(regex("^([a-zA-Z0-9]([a-zA-Z0-9\\-]{0,61}[a-zA-Z0-9])?\\.)+[a-zA-Z]{2,}$", v.domain_name))
    ])
    error_message = "Todos los 'domain_name' deben ser dominios válidos (ej: ssm.us-east-1.amazonaws.com)."
  }

  validation {
    condition = alltrue([
      for k, v in var.phz_config :
      length(v.endpoint_dns_name) > 0
    ])
    error_message = "El campo 'endpoint_dns_name' no puede estar vacío en ninguna entrada de phz_config."
  }

  validation {
    condition = alltrue([
      for k, v in var.phz_config :
      length(v.endpoint_hosted_zone_id) > 0
    ])
    error_message = "El campo 'endpoint_hosted_zone_id' no puede estar vacío en ninguna entrada de phz_config."
  }
}

#######################################
# VPC de Shared Services
# PC-IAC-023: VPC ID se recibe como variable de entrada
#######################################

variable "shared_vpc_id" {
  description = <<-EOT
    ID de la Shared Services VPC donde residen los VPC Endpoints.
    Cada PHZ se asocia automáticamente a esta VPC durante su creación.
  EOT
  type = string
  validation {
    condition     = can(regex("^vpc-", var.shared_vpc_id))
    error_message = "El 'shared_vpc_id' debe tener el formato vpc-xxxxxxxxxx."
  }
}

#######################################
# VPCs Spoke — Autorizaciones Cross-Account
# PC-IAC-023: VPC IDs de spokes se reciben como variables de entrada
#######################################

variable "phz_spoke_vpcs" {
  description = <<-EOT
    Mapa de VPCs spoke que necesitan autorización cross-account para asociarse
    a las PHZ de este módulo. Este módulo crea solo la autorización; la asociación
    real (aws_route53_zone_association) debe ejecutarse en el repo spoke.
    
    Cuando se agrega un spoke nuevo, agregar su vpc_id aquí.
    Si no hay spokes, dejar vacío (default = {}).
  EOT
  type = map(object({
    vpc_id = string
    region = optional(string, "us-east-1")
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, v in var.phz_spoke_vpcs :
      can(regex("^vpc-", v.vpc_id))
    ])
    error_message = "Todos los 'vpc_id' en phz_spoke_vpcs deben comenzar con 'vpc-'."
  }
}
