#
# dns/private-zone/datasource.tf
#

# Obtém o resolver dedicado criado automaticamente para cada VCN regional.
data "oci_core_vcn_dns_resolver_association" "this" {
  for_each = var.vcn_ids

  vcn_id = each.value
}

# Lê as Private Views padrão dos resolvers para permitir que a VCN-SERVICES
# resolva os hostnames gerenciados pelo OCI nas demais VCNs da região.
data "oci_dns_resolver" "this" {
  for_each = data.oci_core_vcn_dns_resolver_association.this

  resolver_id = each.value.dns_resolver_id
  scope       = "PRIVATE"
}
