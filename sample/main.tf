######################################################################
# PC-IAC-013: Orden obligatorio: source → providers → gobernanza → config
# PC-IAC-015: source apunta al módulo padre local (../), en prod usar ref=vX.Y.Z
# PC-IAC-021: Configuración compleja desde local.* (nunca var.* directo)
# PC-IAC-026: Solo el bloque module aquí — PROHIBIDO bloques locals {}
######################################################################

module "phz_endpoints" {
  # A. Fuente del módulo (local para el ejemplo, remoto en producción)
  source = "../"

  # B. Provider inyectado
  providers = {
    aws.project = aws.principal
  }

  # C. Variables de gobernanza
  client      = var.client
  project     = var.project
  environment = var.environment

  # D. Variables transversales — IDs inyectados desde locals.tf
  shared_vpc_id = local.resolved_shared_vpc_id

  # E. Variables de configuración — transformadas en locals.tf (PC-IAC-026)
  phz_config     = local.phz_config_transformed
  phz_spoke_vpcs = local.phz_spoke_vpcs_transformed
}
