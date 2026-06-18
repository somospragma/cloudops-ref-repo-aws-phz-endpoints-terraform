######################################################################
# PC-IAC-007: Outputs granulares con description
# PC-IAC-014: Referencia a outputs del módulo invocado
######################################################################

output "phz_zone_ids" {
  description = "Zone IDs de las PHZ creadas. Usar como input en repos spoke para aws_route53_zone_association."
  value       = module.phz_endpoints.phz_zone_ids
}

output "phz_zone_names" {
  description = "Nombres de dominio de las PHZ creadas."
  value       = module.phz_endpoints.phz_zone_names
}

output "phz_record_fqdns" {
  description = "FQDNs de los registros Alias creados en cada PHZ."
  value       = module.phz_endpoints.phz_record_fqdns
}

output "phz_spoke_authorization_ids" {
  description = "IDs de las autorizaciones cross-account creadas."
  value       = module.phz_endpoints.phz_spoke_authorization_ids
}
