# Permisos IAM para desplegar el módulo PHZ Endpoints

La política [`phz-deployment-policy.json`](./phz-deployment-policy.json) da los permisos mínimos para que Terraform
cree, lea, actualice y destruya lo que despliega este módulo en la **cuenta de red central** (hub). Se asigna a la
identidad que corre `terraform apply`: el rol que asume el pipeline (`deploy_role_arn`) o el perfil local.

El módulo solo crea recursos de Route 53 (PC-IAC-023). No crea VPC, security groups, endpoints ni IAM, así que la
política no incluye permisos de esos servicios. No cubre el acceso al estado de Terraform ni lo que se hace en las
cuentas spoke. Ver [Estado de Terraform](#estado-de-terraform) y [Lo que hacen los spokes](#lo-que-hacen-los-spokes).

## Qué despliega y qué permisos pide

| Recurso | Qué hace | Permisos (Sid) |
|---|---|---|
| `aws_route53_zone.this` | Una Private Hosted Zone por cada entrada de `phz_config`, asociada a `shared_vpc_id` | `Route53CreatePrivateHostedZones`, `Route53EndpointHostedZones`, `Ec2ReadForPrivateHostedZones` |
| `aws_route53_record.this` | Registro alias tipo A hacia el DNS name del VPC Endpoint | `Route53EndpointHostedZones`, `Route53ReadForTerraform` |
| `aws_route53_vpc_association_authorization.this` | Autoriza a cada VPC de `phz_spoke_vpcs` a asociarse a la zona | `Route53EndpointHostedZones` |
| Data sources del Root (`aws_vpc`, `aws_vpc_endpoint`) | Resuelven `shared_vpc_id`, los `vpc_id` de los spokes y el DNS de cada endpoint (PC-IAC-011) | `Ec2ReadForPrivateHostedZones`, `Ec2ReadForRootDataSources` |

Notas sobre el alcance de cada Sid:
- `route53:CreateHostedZone` no tiene tipo de recurso, por eso va sola con `Resource: "*"`.
- El resto de las acciones de zona se acotan a `arn:aws:route53:::hostedzone/*`, y `GetChange` a `arn:aws:route53:::change/*`.
- Las etiquetas de las zonas (`Name`, `additional_tags` y `default_tags` del provider) se escriben con
  `route53:ChangeTagsForResource`. No se necesita `ec2:CreateTags`.
- Route 53 pide `ec2:DescribeVpcs` y `ec2:DescribeRegions` para trabajar con zonas privadas
  ([fuente](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/access-control-managing-permissions.html)).
- `Ec2ReadForRootDataSources` solo hace falta si el Root busca los endpoints con `data "aws_vpc_endpoint"`, como en
  `sample/`. Si el Root recibe `endpoint_dns_name` y `endpoint_hosted_zone_id` directamente desde el módulo de
  endpoints en el mismo apply, se puede quitar ese Sid.

Esta política se armó a partir del código del módulo (`main.tf`) y de la política del hub
(`hub-deployment-policy.json`). No se validó con un `apply` real. Antes de usarla en un ambiente, correr
`aws accessanalyzer validate-policy` y revisar en CloudTrail si algún `AccessDenied` pide una acción adicional.

## Lo que hacen los spokes

Este módulo solo crea la **autorización**. La asociación se hace en cada cuenta spoke, con su propia identidad y su
propia política:
1. El hub agrega el `vpc_id` del spoke en `phz_spoke_vpcs` y aplica, para crear la autorización.
2. El spoke asocia su VPC con `aws_route53_zone_association` (`route53:AssociateVPCWithHostedZone`).
   Ver [asociar VPC y zona privada de cuentas distintas](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/hosted-zone-private-associate-vpcs-different-accounts.html).

## Crear la política y asignarla con la AWS CLI

Se necesita una identidad con permisos de IAM en la cuenta de red central. Desde la raíz del módulo:

```bash
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
POLICY_NAME=PhzEndpointsDeployment

# 1. Validar la política con IAM Access Analyzer (no la crea)
aws accessanalyzer validate-policy \
  --policy-type IDENTITY_POLICY \
  --policy-document file://iam-permissions/phz-deployment-policy.json

# 2. Crear la política administrada
aws iam create-policy \
  --policy-name "$POLICY_NAME" \
  --description "Despliegue del modulo PHZ Endpoints (Private Hosted Zones, registros alias y autorizaciones)" \
  --policy-document file://iam-permissions/phz-deployment-policy.json
```

**Pipeline: asignarla al rol de despliegue.** El rol `<rol-de-despliegue>` es el de `deploy_role_arn`.

```bash
aws iam attach-role-policy \
  --role-name <rol-de-despliegue> \
  --policy-arn "arn:aws:iam::${ACCOUNT_ID}:policy/${POLICY_NAME}"
```

**Ejecución local: asignarla a un grupo.**

```bash
aws iam attach-group-policy \
  --group-name <grupo-de-red> \
  --policy-arn "arn:aws:iam::${ACCOUNT_ID}:policy/${POLICY_NAME}"
```

**Actualizar la política** cuando cambie el JSON. IAM guarda hasta 5 versiones: si ya hay 5, primero se borra la más
vieja con `aws iam delete-policy-version`.

```bash
aws iam create-policy-version \
  --policy-arn "arn:aws:iam::${ACCOUNT_ID}:policy/${POLICY_NAME}" \
  --policy-document file://iam-permissions/phz-deployment-policy.json \
  --set-as-default
```

**Comprobar que se asignó:**

```bash
aws iam list-attached-role-policies --role-name <rol-de-despliegue>
```

## Estado de Terraform

El backend `s3` necesita, sobre el bucket del estado, `s3:ListBucket` en el bucket y `s3:GetObject`, `s3:PutObject` y
`s3:DeleteObject` en la clave del estado (y en su `.tflock` si se usa `use_lockfile`). Si el bucket cifra con una
llave KMS propia, también `kms:Encrypt`, `kms:Decrypt` y `kms:GenerateDataKey` sobre esa llave. Esos permisos dependen
del bucket de cada cuenta, por eso no van en esta política.

## Endurecer la política (opcional)

- **Limitar las autorizaciones DNS.** En `Route53EndpointHostedZones`, la condición `route53:VPCs` limita
  `CreateVPCAssociationAuthorization` a las VPC de los spokes conocidos.
- **Limitar las zonas por nombre de VPC.** `CreateHostedZone` admite las condiciones `route53:VPCs` y
  `route53:VPCRegion`, útiles para que solo se puedan crear zonas asociadas a la VPC compartida.
- **Limitar la región.** `aws:RequestedRegion` aplica a los Sid de EC2, no a los de Route 53, que es un servicio global.

## Fuentes

- [Service Authorization Reference: Amazon Route 53](https://docs.aws.amazon.com/service-authorization/latest/reference/list_route53.html): `CreateHostedZone` sin tipo de recurso, `CreateVPCAssociationAuthorization`, `GetChange` sobre `change` y la condición `route53:VPCs`.
- [Managing access permissions for Route 53](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/access-control-managing-permissions.html): `ec2:DescribeVpcs` y `ec2:DescribeRegions` para zonas privadas.
- [Associating a VPC and a private hosted zone created with different accounts](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/hosted-zone-private-associate-vpcs-different-accounts.html): la autorización en el hub y la asociación en la cuenta del VPC.
- Código del módulo: `main.tf` (`aws_route53_zone`, `aws_route53_record`, `aws_route53_vpc_association_authorization`).
