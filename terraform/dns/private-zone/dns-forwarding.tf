#
# dns/private-zone/dns-forwarding.tf
#

# Listener que recebe consultas DNS encaminhadas pela outra região.
resource "oci_dns_resolver_endpoint" "cross_region_listener" {
  count = var.cross_region_dns == null ? 0 : 1

  name              = "dns_listener_${var.region_key}_cross_region"
  resolver_id       = data.oci_core_vcn_dns_resolver_association.this["services"].dns_resolver_id
  subnet_id         = var.cross_region_dns.resolver_endpoint_subnet_id
  scope             = "PRIVATE"
  endpoint_type     = "VNIC"
  is_listening      = true
  is_forwarding     = false
  listening_address = local.cross_region_dns_addresses[var.region_key].listening
}

# Forwarder que envia consultas DNS para o listener da outra região.
resource "oci_dns_resolver_endpoint" "cross_region_forwarder" {
  count = var.cross_region_dns == null ? 0 : 1

  name          = "dns_forwarder_${var.region_key}_cross_region"
  resolver_id   = data.oci_core_vcn_dns_resolver_association.this["services"].dns_resolver_id
  subnet_id     = var.cross_region_dns.resolver_endpoint_subnet_id
  scope         = "PRIVATE"
  endpoint_type = "VNIC"
  is_listening  = false
  is_forwarding = true
}

# Forwarder da VCN-FIREWALL. Ele envia consultas para o listener local da
# VCN-SERVICES, que é responsável pelo encaminhamento para a outra região.
resource "oci_dns_resolver_endpoint" "firewall_forwarder" {
  count = var.cross_region_dns == null ? 0 : 1

  name          = "dns_forwarder_firewall_${var.region_key}"
  resolver_id   = data.oci_core_vcn_dns_resolver_association.this["firewall"].dns_resolver_id
  subnet_id     = var.cross_region_dns.firewall_endpoint_subnet_id
  scope         = "PRIVATE"
  endpoint_type = "VNIC"
  is_listening  = false
  is_forwarding = true
}
