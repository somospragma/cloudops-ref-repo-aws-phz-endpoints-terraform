######################################################################
# PC-IAC-007: Outputs granulares con description obligatoria
# PC-IAC-014: Splat expressions para extracción limpia de colecciones
######################################################################

output "phz_zone_ids" {
  description = "Mapa de Zone IDs de las PHZ creadas, indexado por key del mapa phz_config. Usar como input en los repos spoke para aws_route53_zone_association."
  value = {
    for k, v in aws_route53_zone.this : k => v.zone_id
  }
}

output "phz_zone_names" {
  description = "Mapa de nombres de dominio de las PHZ creadas, indexado por key del mapa phz_config."
  value = {
    for k, v in aws_route53_zone.this : k => v.name
  }
}

output "phz_name_servers" {
  description = "Mapa de name servers de las PHZ creadas. Informativo para diagnóstico."
  value = {
    for k, v in aws_route53_zone.this : k => v.name_servers
  }
}

output "phz_record_fqdns" {
  description = "Mapa de FQDNs de los registros Alias creados por la PHZ, indexado por key del mapa phz_config."
  value = {
    for k, v in aws_route53_record.this : k => v.fqdn
  }
}

output "phz_spoke_authorization_ids" {
  description = "Mapa de IDs de las autorizaciones cross-account creadas (formato: {phz_key}--{spoke_key}). Confirma qué combinaciones PHZ-Spoke están autorizadas."
  value = {
    for k, v in aws_route53_vpc_association_authorization.this : k => v.id
  }
}
