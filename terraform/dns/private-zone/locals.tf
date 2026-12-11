#
# dns/private-zone/locals.tf
#

locals {
  # Cada região possui uma zona distinta para evitar respostas ambíguas no
  # forwarding DNS entre GRU e VCP.
  domain_name       = "${var.region_key}.ocipizza.internal"
  private_view_name = "${var.region_key}-ocipizza-internal"

  remote_region_key = var.region_key == "gru" ? "vcp" : "gru"

  mysql_domains = {
    write = "mysql-write.${local.domain_name}"
    read  = "mysql-read.${local.domain_name}"
  }

  # Aliases regionais para os endpoints canônicos de escrita e leitura.
  mysql_aliases = {
    gru = {
      domain = "mysql-gru.${local.domain_name}"
      target = "${local.mysql_domains.write}."
    }
    vcp = {
      domain = "mysql-vcp.${local.domain_name}"
      target = "${local.mysql_domains.read}."
    }
  }

  # Endereços fixos dos endpoints DNS usados para o forwarding entre regiões.
  # Eles pertencem às sub-redes de serviços de cada região.
  cross_region_dns_addresses = {
    gru = {
      listening = "10.74.10.53"
      remote    = "10.84.10.53"
    }
    vcp = {
      listening = "10.84.10.53"
      remote    = "10.74.10.53"
    }
  }

  redis_domain = "redis.${local.domain_name}"
  redis_fqdn   = "${trimsuffix(trimspace(var.redis_fqdn), ".")}."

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
