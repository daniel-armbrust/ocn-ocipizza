#
# dns/private-zone/records.tf
#

# Endpoints físicos e lógicos do MySQL. mysql-write aponta para GRU nas duas
# zonas; mysql-read usa split-horizon e aponta para o banco da região da view.
resource "oci_dns_rrset" "mysql" {
  for_each = var.mysql_endpoints

  zone_name_or_id = oci_dns_zone.this.id
  domain          = local.mysql_domains[each.key]
  rtype           = "A"

  items {
    domain = local.mysql_domains[each.key]
    rdata  = each.value
    rtype  = "A"
    ttl    = 60
  }
}

# Endpoints físicos e lógicos do Redis. Registros A evitam depender da Private
# View gerenciada da VCN-SERVICES para resolver um destino CNAME privado.
resource "oci_dns_rrset" "redis" {
  for_each = var.redis_endpoints

  zone_name_or_id = oci_dns_zone.this.id
  domain          = local.redis_domains[each.key]
  rtype           = "A"

  items {
    domain = local.redis_domains[each.key]
    rdata  = each.value
    rtype  = "A"
    ttl    = 30
  }
}

# Nomes estáveis das filas regionais. Os dois registros são publicados nas
# duas zonas privadas para permitir acesso explícito à fila de cada região.
resource "oci_dns_rrset" "queue" {
  for_each = local.queue_domains

  zone_name_or_id = oci_dns_zone.this.id
  domain          = each.value
  rtype           = "CNAME"

  items {
    domain = each.value
    rdata  = local.queue_fqdns[each.key]
    rtype  = "CNAME"
    ttl    = 60
  }
}
