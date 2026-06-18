######################################################################
# PC-IAC-002: Variables con type, description y validation
# PC-IAC-026: Variables del ejemplo — tipos explícitos
######################################################################

variable "client" {
  description = "Nombre del cliente"
  type        = string
  validation {
    condition     = length(var.client) > 0
    error_message = "El campo 'client' no puede estar vacío."
  }
}

variable "project" {
  description = "Nombre del proyecto"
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

variable "shared_vpc_id" {
  description = "ID de la Shared Services VPC. Dejar vacío para inyectar desde data source."
  type        = string
  default     = ""
}

variable "phz_config" {
  description = "Mapa de configuración de PHZ. Los campos vacíos se inyectan en locals.tf desde outputs del módulo vpc-endpoint."
  type = map(object({
    domain_name             = string
    endpoint_dns_name       = string
    endpoint_hosted_zone_id = string
    record_name             = optional(string, "")
    additional_tags         = optional(map(string), {})
  }))
  default = {}
}

variable "phz_spoke_vpcs" {
  description = "Mapa de VPCs spoke para autorizaciones. Los vpc_id vacíos se inyectan en locals.tf desde data source."
  type = map(object({
    vpc_id = string
    region = optional(string, "us-east-1")
  }))
  default = {}
}
