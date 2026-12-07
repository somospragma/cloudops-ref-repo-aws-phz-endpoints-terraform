######################################################################
# PC-IAC-003: Nomenclatura estándar via local.phz_names
# PC-IAC-004: Tags con merge() — Name + additional_tags
# PC-IAC-005: provider = aws.project en cada recurso
# PC-IAC-010: for_each obligatorio para todas las colecciones
# PC-IAC-023: Módulo solo crea recursos de DNS (PHZ, records, auth)
#             No crea VPC, SG, ni IAM
######################################################################

######################################################################
# 1. Private Hosted Zones (PHZ)
#    Una PHZ por cada Interface Endpoint configurado
#    Asociada a la Shared Services VPC donde viven los endpoints
######################################################################
resource "aws_route53_zone" "this" {
  provider = aws.project
  for_each = var.phz_config

  name = each.value.domain_name

  vpc {
    vpc_id = var.shared_vpc_id
  }

  tags = merge(
    {
      Name = local.phz_names[each.key]
    },
    each.value.additional_tags
  )

  # lifecycle: ignore_changes en vpc permite que los spokes asocien
  # sus VPCs (aws_route53_zone_association) sin que Terraform
  # intente remover esas asociaciones externas en el próximo plan.
  # PC-IAC-010: ignore_changes está permitido para atributos
  # gestionados por agentes externos (repos spoke).
  lifecycle {
    ignore_changes = [vpc]
  }
}

######################################################################
# 2. Registros Alias tipo A
#    Cada registro apunta al DNS name del VPC Endpoint Interface
#    El record_name vacío = apex (resuelve el dominio raíz de la PHZ)
#    El record_name "*" = wildcard (requerido por ecr-dkr)
######################################################################
resource "aws_route53_record" "this" {
  provider = aws.project
  for_each = var.phz_config

  zone_id = aws_route53_zone.this[each.key].zone_id
  name    = each.value.record_name
  type    = "A"

  alias {
    name                   = each.value.endpoint_dns_name
    zone_id                = each.value.endpoint_hosted_zone_id
    evaluate_target_health = true
  }
}

######################################################################
# 3. Autorizaciones Cross-Account
#    Permite que los repos spoke (cuentas distintas) ejecuten
#    aws_route53_zone_association para sus VPCs.
#    La autorización NO realiza la asociación — solo la habilita.
#    La asociación real se ejecuta en el módulo raíz de cada spoke.
######################################################################
resource "aws_route53_vpc_association_authorization" "this" {
  provider = aws.project
  for_each = local.phz_spoke_authorizations

  zone_id    = aws_route53_zone.this[each.value.phz_key].zone_id
  vpc_id     = each.value.vpc_id
  vpc_region = each.value.region
}
