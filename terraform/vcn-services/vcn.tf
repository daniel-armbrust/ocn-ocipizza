#
# vcn-services/vcn.tf
#

resource "oci_core_vcn" "this" {
  compartment_id = var.compartment_id
  cidr_blocks    = [local.config.cidr_block]
  is_ipv6enabled = false
  display_name   = local.config.name
  dns_label      = local.config.dns_label
}
