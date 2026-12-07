# Módulo de Referencia: cloudops-ref-repo-aws-phz-endpoints-terraform

## Descripción

Este módulo crea **Private Hosted Zones (PHZ)** en Route 53 para resolver DNS de VPC Endpoints Interface centralizados en una Shared Services VPC, en arquitecturas Hub-Spoke. Es la alternativa a Route 53 Profiles (~$540/mes) con un costo de ~$6/mes.

**Recursos que gestiona:**
- `aws_route53_zone` — PHZ privada por cada endpoint Interface
- `aws_route53_record` — Registro Alias tipo A apuntando al DNS del endpoint
- `aws_route53_vpc_association_authorization` — Autorización cross-account para spokes

**Flujo DNS:**
```
Spoke VPC → query ssm.us-east-1.amazonaws.com
  → PHZ responde con IP privada del endpoint en Shared VPC
  → Tráfico via TGW
  → VPC Endpoint Interface → AWS SSM
```

## Arquitectura

```
┌─ Hub Account ─────────────────────────────────────────────┐
│  Shared Services VPC                                      │
│  ├── VPC Endpoint: ssm (Interface, private_dns=false)     │
│  └── ... (N endpoints)                                    │
│                                                           │
│  PHZ: ssm.us-east-1.amazonaws.com                         │
│  ├── Asociada a: Shared VPC ✓ (durante creación)          │
│  ├── Record Alias A → endpoint DNS name                   │
│  └── Autorización: vpc-spoke-1, vpc-spoke-2...            │
└───────────────────────────────────────────────────────────┘
          │ (Autorizaciones creadas por este módulo)
          ▼
┌─ Spoke Account ───────────────────────────────────────────┐
│  VPC Spoke                                                │
│  └── aws_route53_zone_association (repo spoke)            │
│      → Resuelve ssm.us-east-1.amazonaws.com               │
│        a IP privada del endpoint centralizado             │
└───────────────────────────────────────────────────────────┘
```

## Caso Especial: ECR DKR

El endpoint `ecr-dkr` requiere un registro wildcard (`*`) porque las imágenes Docker usan subdominios dinámicos (`<account>.dkr.ecr.<region>.amazonaws.com`). Configurar `record_name = "*"` en la entrada correspondiente.

## Requisitos

| Nombre | Versión |
|--------|---------|
| terraform | >= 1.0.0 |
| aws provider | >= 5.0.0 |

## Permisos IAM
La política mínima para desplegar el módulo y su guía de asignación están en [`iam-permissions/`](./iam-permissions/README.md).

## Uso

```hcl
module "phz_endpoints" {
  source = "git::https://github.com/somospragma/cloudops-ref-repo-aws-phz-endpoints-terraform.git?ref=v1.0.0"

  providers = {
    aws.project = aws.principal
  }

  client      = var.client
  project     = var.project
  environment = var.environment

  shared_vpc_id = module.shared_services_vpc.vpc_id

  phz_config = local.phz_config_transformed  # construido en locals.tf del Root

  phz_spoke_vpcs = {
    "sopp-ficohsa-prod-01" = {
      vpc_id = "vpc-0abc123..."
      region = "us-east-1"
    }
  }
}
```

## Inputs

| Nombre | Descripción | Tipo | Requerido |
|--------|-------------|------|:---------:|
| `client` | Nombre del cliente | `string` | Sí |
| `project` | Nombre del proyecto | `string` | Sí |
| `environment` | Entorno: dev, qa, prod, pdn | `string` | Sí |
| `shared_vpc_id` | ID de la Shared Services VPC donde viven los endpoints | `string` | Sí |
| `phz_config` | Mapa de configuración de PHZ | `map(object)` | No (default `{}`) |
| `phz_spoke_vpcs` | Mapa de VPCs spoke para autorizaciones cross-account | `map(object)` | No (default `{}`) |

### Estructura de `phz_config`

```hcl
phz_config = {
  "ssm" = {
    domain_name             = "ssm.us-east-1.amazonaws.com"
    endpoint_dns_name       = "vpce-xxx.ssm.us-east-1.vpce.amazonaws.com"
    endpoint_hosted_zone_id = "Z1HUB..."
    record_name             = ""        # vacío = apex. "*" = wildcard (ecr-dkr)
    additional_tags         = {}        # opcional
  }
}
```

### Estructura de `phz_spoke_vpcs`

```hcl
phz_spoke_vpcs = {
  "nombre-spoke" = {
    vpc_id = "vpc-xxxxxxxxx"
    region = "us-east-1"   # opcional, default us-east-1
  }
}
```

## Outputs

| Nombre | Descripción |
|--------|-------------|
| `phz_zone_ids` | Map de Zone IDs por key. Input necesario para los repos spoke. |
| `phz_zone_names` | Map de nombres de dominio por key. |
| `phz_name_servers` | Map de name servers (diagnóstico). |
| `phz_record_fqdns` | Map de FQDNs de los registros Alias. |
| `phz_spoke_authorization_ids` | Map de IDs de autorizaciones cross-account. |

## Mapeo service_name → PHZ domain

| Key | service_name | PHZ Domain | record_name |
|-----|-------------|-----------|-------------|
| ssm | com.amazonaws.us-east-1.ssm | ssm.us-east-1.amazonaws.com | `""` |
| ssmmessages | com.amazonaws.us-east-1.ssmmessages | ssmmessages.us-east-1.amazonaws.com | `""` |
| ec2messages | com.amazonaws.us-east-1.ec2messages | ec2messages.us-east-1.amazonaws.com | `""` |
| ec2 | com.amazonaws.us-east-1.ec2 | ec2.us-east-1.amazonaws.com | `""` |
| sts | com.amazonaws.us-east-1.sts | sts.us-east-1.amazonaws.com | `""` |
| ecr-api | com.amazonaws.us-east-1.ecr.api | api.ecr.us-east-1.amazonaws.com | `""` |
| ecr-dkr | com.amazonaws.us-east-1.ecr.dkr | dkr.ecr.us-east-1.amazonaws.com | `"*"` |
| ecs | com.amazonaws.us-east-1.ecs | ecs.us-east-1.amazonaws.com | `""` |
| logs | com.amazonaws.us-east-1.logs | logs.us-east-1.amazonaws.com | `""` |
| monitoring | com.amazonaws.us-east-1.monitoring | monitoring.us-east-1.amazonaws.com | `""` |
| bedrock-runtime | com.amazonaws.us-east-1.bedrock-runtime | bedrock-runtime.us-east-1.amazonaws.com | `""` |
| bedrock-agent-runtime | com.amazonaws.us-east-1.bedrock-agent-runtime | bedrock-agent-runtime.us-east-1.amazonaws.com | `""` |

## Cumplimiento PC-IAC

| Regla | Implementación |
|-------|---------------|
| PC-IAC-001 | Estructura completa: 10 archivos raíz + 8 en `sample/` |
| PC-IAC-002 | Variables con `type`, `description` y `validation` en todas las entradas |
| PC-IAC-003 | Nomenclatura `{client}-{project}-{environment}-phz-{key}` en `locals.tf` |
| PC-IAC-004 | Tags con `merge()`: `Name` + `additional_tags` en cada recurso |
| PC-IAC-005 | `configuration_aliases = [aws.project]` en `versions.tf`; `provider = aws.project` en cada recurso |
| PC-IAC-007 | Outputs granulares (zone_ids, zone_names, record_fqdns, authorization_ids) |
| PC-IAC-009 | `map(object)` con `optional()` en variables; inyección dinámica con `length()` + ternario en `sample/locals.tf` |
| PC-IAC-010 | `for_each` en los 3 recursos; `ignore_changes = [vpc]` justificado para asociaciones externas |
| PC-IAC-011 | Sin Data Sources en el módulo; todos en `sample/data.tf` |
| PC-IAC-023 | Módulo solo crea PHZ, records y autorizaciones. No crea VPC, SG, IAM ni endpoints |
| PC-IAC-025 | El `domain_name` (contenido de la PHZ) viene del Root; el módulo solo agrega el tag `Name` |
| PC-IAC-026 | Flujo `tfvars → variables.tf → data.tf → locals.tf → main.tf → ../` en `sample/` |

## Decisiones de Diseño

### `lifecycle { ignore_changes = [vpc] }`
La PHZ se crea con la Shared Services VPC en el bloque `vpc {}`. Los repos spoke luego ejecutan `aws_route53_zone_association` desde sus propias cuentas, añadiendo sus VPCs a la PHZ. Sin `ignore_changes`, Terraform intentaría eliminar esas asociaciones en el próximo `plan`, rompiendo la resolución DNS en los spokes. Esta es exactamente la excepción permitida por PC-IAC-010 (atributos gestionados por agentes externos).

### `private_dns_enabled = false` en endpoints
Este módulo asume que los endpoints Interface tienen `private_dns_enabled = false`. Si fuera `true`, AWS Route 53 crearía automáticamente registros DNS privados, colisionando con las PHZ de este módulo.

### Cross-product de autorizaciones
El `local.phz_spoke_authorizations` genera un mapa plano con claves `{phz_key}--{spoke_key}` para cada combinación PHZ × Spoke VPC. Este patrón permite añadir spokes o PHZs sin modificar la lógica del módulo.

## Referencias

- [AWS Whitepaper: Centralized access to VPC private endpoints](https://docs.aws.amazon.com/whitepapers/latest/building-scalable-secure-multi-vpc-network-infrastructure/centralized-access-to-vpc-private-endpoints.html)
- [CHANGELOG](./CHANGELOG.md)
