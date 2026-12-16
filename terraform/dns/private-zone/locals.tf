#
# dns/private-zone/locals.tf
#

locals {
  # Cada região mantém uma zona independente com o mesmo namespace. Os nomes
  # lógicos podem ter respostas regionais diferentes por meio de split-horizon.
  domain_name       = "ocipizza.internal"
  private_view_name = "${var.region_key}-ocipizza-internal"

  mysql_domains = {
    gru   = "mysql-gru.${local.domain_name}"
    vcp   = "mysql-vcp.${local.domain_name}"
    write = "mysql-write.${local.domain_name}"
    read  = "mysql-read.${local.domain_name}"
  }

  redis_domains = {
    gru   = "redis-gru.${local.domain_name}"
    vcp   = "redis-vcp.${local.domain_name}"
    write = "redis-write.${local.domain_name}"
    read  = "redis-read.${local.domain_name}"
  }

  redis_fqdns = {
    for key, fqdn in var.redis_fqdns :
    key => "${trimsuffix(trimspace(fqdn), ".")}."
  }

  queue_domains = {
    gru = "queue-gru.${local.domain_name}"
    vcp = "queue-vcp.${local.domain_name}"
  }

  # messages_endpoint é uma URL HTTPS; registros CNAME aceitam somente o
  # hostname e devem usar o ponto final para representar um nome absoluto.
  queue_fqdns = {
    for key, endpoint in var.queue_messages_endpoints :
    key => "${trimsuffix(split("/", trimprefix(trimspace(endpoint), "https://"))[0], ".")}."
  }
}
