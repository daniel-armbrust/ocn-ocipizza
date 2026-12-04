#
# vcn-oke/subnet.tf
#

resource "oci_core_subnet" "this" {
  for_each = local.config.subnets

  compartment_id    = var.compartment_id
  vcn_id            = oci_core_vcn.this.id
  dhcp_options_id   = oci_core_dhcp_options.this.id
  route_table_id    = local.route_table_ids[each.key]
  security_list_ids = [local.security_list_ids[each.key]]
  display_name      = each.value.name
  cidr_block        = each.value.cidr_block
  # Subnets usadas por endpoints privados do OCI DevOps devem ser IPv4-only.
  # As demais subnets continuam podendo declarar um CIDR IPv6.
  ipv6cidr_block             = try(each.value.ipv6_cidr_block, null)
  dns_label                  = each.value.dns_label
  prohibit_public_ip_on_vnic = each.value.prohibit_public_ip
}
