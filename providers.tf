######################################################################
# PC-IAC-005: El provider se inyecta desde el Root (IaC de Referencia)
# El módulo declara el alias aws.project en versions.tf.
# No se configura ningún provider aquí; el Root inyecta:
#
#   providers = {
#     aws.project = aws.principal
#   }
######################################################################
