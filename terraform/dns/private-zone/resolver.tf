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
  # A VCN-OKE anexa somente a view padrão da VCN-SERVICES, necessária para
  # resolver os destinos dos CNAMEs gerenciados do OCI Cache.
  dynamic "attached_views" {
    for_each = (
      contains(["services", "firewall"], each.key)
      ? toset([
        for key, resolver in data.oci_dns_resolver.this : resolver.default_view_id
        if key != each.key
      ])
      : each.key == "oke"
      ? toset([data.oci_dns_resolver.this["services"].default_view_id])
      : toset([])
    )

    content {
      view_id = attached_views.value
    }
  }
}
