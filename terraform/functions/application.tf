#
# functions/application.tf
#

# Application compartilhada que fornece rede e isolamento para as Functions do
# OCI Pizza. A Function e sua imagem serão construídas, publicadas e criadas
# pelo OCI DevOps, fora do gerenciamento direto deste módulo Terraform.
resource "oci_functions_application" "this" {
  compartment_id = var.compartment_id
  display_name   = local.application_name
  shape          = "GENERIC_X86"
  subnet_ids     = var.subnet_ids
}
