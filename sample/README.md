# Ejemplo de Uso — cloudops-ref-repo-aws-phz-endpoints-terraform

## Descripción

Este directorio contiene un ejemplo funcional del módulo de Private Hosted Zones para VPC Endpoints centralizados. Demuestra el patrón Hub-Spoke con 4 endpoints de ejemplo (SSM, SSMMessages, ECR API, ECR DKR).

## Pre-requisitos

- Terraform >= 1.0.0
- AWS CLI configurado con perfil que tenga acceso a la cuenta Hub
- VPC Endpoints Interface creados previamente en la Shared Services VPC
- VPCs spoke existentes con sus tags de nomenclatura estándar

## Ejecución

```bash
cd sample/

# 1. Configurar credenciales
export AWS_PROFILE=hub-account-profile

# 2. Editar terraform.tfvars si necesitas ajustar valores

# 3. Inicializar
terraform init

# 4. Revisar el plan
terraform plan

# 5. Aplicar
terraform apply
```

## Flujo de Datos (PC-IAC-026)

```
terraform.tfvars → variables.tf → data.tf → locals.tf → main.tf → ../
     (config)        (tipos)     (IDs reales)  (merge)   (módulo padre)
```

## Outputs Importantes

Los `phz_zone_ids` generados son el input necesario para el repo spoke:

```hcl
# En el repo spoke (sopp-iac-tf-networking-ficohsa-01)
hub_phz_zone_ids = {
  "ssm"         = "<zone_id>"
  "ssmmessages" = "<zone_id>"
  "ecr-api"     = "<zone_id>"
  "ecr-dkr"     = "<zone_id>"
}
```
