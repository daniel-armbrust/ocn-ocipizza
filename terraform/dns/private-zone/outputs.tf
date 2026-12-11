#
# dns/private-zone/outputs.tf
#

output "zone_id" {
  description = "OCID da zona DNS privada regional <região>.ocipizza.internal."
  value       = oci_dns_zone.this.id
}

output "view_id" {
  description = "OCID da Private View regional associada aos resolvers."
  value       = oci_dns_view.this.id
}

output "resolver_ids" {
  description = "Mapa dos OCIDs dos resolvers associados à Private View."
  value = {
    for key, resolver in data.oci_core_vcn_dns_resolver_association.this :
    key => resolver.dns_resolver_id
  }
}

output "mysql_write_hostname" {
  description = "Hostname privado usado para acessar o MySQL primary."
  value       = local.mysql_domains.write
}

output "cross_region_listener_address" {
  description = "Endereço IP do listener DNS regional para consultas da outra região."
  value       = try(oci_dns_resolver_endpoint.cross_region_listener[0].listening_address, null)
}

output "cross_region_forwarder_address" {
  description = "Endereço IP do endpoint DNS regional de forwarding."
  value       = try(oci_dns_resolver_endpoint.cross_region_forwarder[0].forwarding_address, null)
}
