# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-07

### Added
- **First Official Release**
- Creación de `aws_route53_zone` (Private Hosted Zones) para resolución DNS de VPC Endpoints centralizados
- Creación de `aws_route53_record` tipo Alias A apuntando al DNS name del endpoint
- Soporte de wildcard record (`*`) para el caso especial de `ecr-dkr`
- Creación de `aws_route53_vpc_association_authorization` para autorización cross-account de VPCs spoke
- Cumplimiento completo PC-IAC-001 a PC-IAC-026
- Directorio `sample/` con ejemplo funcional Hub-Spoke
- Patrón de transformación en `sample/locals.tf` (PC-IAC-026)
- Directorio `iam-permissions/` con la política IAM mínima de despliegue (`phz-deployment-policy.json`) y su guía de asignación
