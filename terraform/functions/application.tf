#
# functions/application.tf
#

# Application compartilhada que fornece rede e isolamento para as futuras
# Functions do OCI Pizza na região.
resource "oci_functions_application" "this" {
  compartment_id = var.compartment_id
  display_name   = local.application_name
  shape          = "GENERIC_X86"
  subnet_ids     = var.subnet_ids
}
