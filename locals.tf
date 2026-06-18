######################################################################
# PC-IAC-003: Nomenclatura centralizada en locals.tf
# PC-IAC-009: Lógica de transformación exclusiva en locals
# PC-IAC-012: Único bloque locals, orden jerárquico
# PC-IAC-025: El nombre viene construido desde el Root; el módulo
#             solo agrega sufijos/prefijos internos necesarios
######################################################################

locals {
  ##################################################################
  # Prefijo de gobernanza base
  # PC-IAC-003: {client}-{project}-{environment}-{type}-{key}
  ##################################################################
  governance_prefix = "${var.client}-${var.project}-${var.environment}"

  ##################################################################
  # Nombres de PHZ
  # El módulo construye el tag Name interno usando el key del mapa
  # PC-IAC-025: El domain_name (contenido de la PHZ) viene del Root
  ##################################################################
  phz_names = {
    for key, config in var.phz_config :
    key => "${local.governance_prefix}-phz-${key}"
  }

  ##################################################################
  # Cross-product: PHZ × Spoke VPCs → Autorizaciones
  # Para cada PHZ y cada spoke VPC se genera una clave única
  # PC-IAC-010: Mapa plano para uso con for_each
  ##################################################################
  phz_spoke_authorizations = {
    for pair in flatten([
      for phz_key, phz_config in var.phz_config : [
        for spoke_key, spoke_config in var.phz_spoke_vpcs : {
          auth_key = "${phz_key}--${spoke_key}"
          phz_key  = phz_key
          vpc_id   = spoke_config.vpc_id
          region   = spoke_config.region
        }
      ]
    ]) : pair.auth_key => pair
  }
}
