#
# dns/private-zone/resolver.tf
#

# Anexa a Private View ao resolver de cada VCN. As sub-redes dessas VCNs já
# usam VcnLocalPlusInternet nos DHCP Options e passam a resolver a zona.
resource "oci_dns_resolver" "this" {
  for_each = data.oci_core_vcn_dns_resolver_association.this

  resolver_id = each.value.dns_resolver_id
  scope       = "PRIVATE"

  attached_views {
    view_id = oci_dns_view.this.id
  }

  # As VCNs-SERVICES e FIREWALL consultam as Private Views padrão das demais
  # VCNs para resolver hostnames internos, como os endpoints privados do OKE.
  dynamic "attached_views" {
    for_each = contains(["services", "firewall"], each.key) ? toset([
      for key, resolver in data.oci_dns_resolver.this : resolver.default_view_id
      if key != each.key
    ]) : toset([])

    content {
      view_id = attached_views.value
    }
  }

  # Encaminha consultas dos hostnames gerenciados pelo OCI para a região
  # remota através do endpoint de forwarding desta VCN.
  dynamic "rules" {
    for_each = contains(["services", "firewall"], each.key) && var.cross_region_dns != null ? [var.cross_region_dns] : []

    content {
      action                  = "FORWARD"
      destination_addresses = each.key == "services" ? [
        local.cross_region_dns_addresses[var.region_key].remote
      ] : [
        local.cross_region_dns_addresses[var.region_key].listening
      ]
      qname_cover_conditions = ["${local.remote_region_key}.ocipizza.internal."]
      source_endpoint_name   = (each.key == "services"
        ? oci_dns_resolver_endpoint.cross_region_forwarder[0].name
        : oci_dns_resolver_endpoint.firewall_forwarder[0].name)
    }
  }
}
