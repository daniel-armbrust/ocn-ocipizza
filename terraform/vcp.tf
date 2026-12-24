#
# vcp.tf
#

# VCN-FIREWALL em Vinhedo.
module "vcn_firewall_vcp" {
  source = "./vcn-firewall"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"
  drg_id         = module.drg_vcp.drg_id
}

# VCN-OKE em Vinhedo.
module "vcn_oke_vcp" {
  source = "./vcn-oke"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"
  drg_id         = module.drg_vcp.drg_id
}

# Cluster OKE Basic em Vinhedo com Flannel e Managed Nodes. Somente um dos
# módulos OKE desta região deve permanecer habilitado por vez.
module "oke_vcp" {
  source = "./oke/basic-flannel"

  providers = {
    oci = oci.vcp
  }

  compartment_id          = var.compartment_id
  region_key              = "vcp"
  vcn_id                  = module.vcn_oke_vcp.vcn_id
  load_balancer_subnet_id = module.vcn_oke_vcp.subnet_ids.loadbalancer
  kube_api_subnet_id      = module.vcn_oke_vcp.subnet_ids.kube_api
  worker_subnet_id        = module.vcn_oke_vcp.subnet_ids.worker_nodes
  ssh_public_key          = local.ssh_public_keys.oke
}

# Cluster OKE Enhanced em Vinhedo com OCI VCN-Native Pod Networking e Virtual
# Nodes. O módulo será implementado posteriormente. Para usá-lo, comente o
# módulo Basic acima e descomente este bloco.
# module "oke_vcp" {
#   source = "./oke/enhanced-virtual-nodes"
#
#   providers = {
#     oci = oci.vcp
#   }
#
#   compartment_id          = var.compartment_id
#   region_key              = "vcp"
#   vcn_id                  = module.vcn_oke_vcp.vcn_id
#   load_balancer_subnet_id = module.vcn_oke_vcp.subnet_ids.loadbalancer
#   kube_api_subnet_id      = module.vcn_oke_vcp.subnet_ids.kube_api
#   worker_subnet_id        = module.vcn_oke_vcp.subnet_ids.worker_nodes
#   pod_subnet_id           = module.vcn_oke_vcp.subnet_ids.pods
# }

# VCN-DB em Vinhedo.
module "vcn_db_vcp" {
  source = "./vcn-db"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"
  drg_id         = module.drg_vcp.drg_id
}

# MySQL secondary em Vinhedo. O DB System nasce como clone cross-region de
# GRU, mantém um canal assíncrono e não aceita escritas da aplicação.
module "mysql_vcp" {
  source = "./mysql"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"
  subnet_id      = module.vcn_db_vcp.subnet_ids.mysql
  admin_username = module.vault_gru.mysql_credentials.admin_username
  admin_password = module.vault_gru.mysql_credentials.admin_password
}

# VCN-SERVICES em Vinhedo.
module "vcn_services_vcp" {
  source = "./vcn-services"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"
  drg_id         = module.drg_vcp.drg_id
}

# Application de produção do OCI Functions executada na subnet privada da
# VCN-SERVICES em Vinhedo. A Application de staging é criada separadamente.
module "functions_vcp" {
  source = "./functions"

  providers = {
    oci = oci.vcp
  }

  compartment_id                 = var.compartment_id
  region_key                     = "vcp"
  function_env                   = "production"
  subnet_ids                     = [module.vcn_services_vcp.subnet_ids.services]
  oci_dns_zone_id                = module.dns_public.zone_id
  oci_acme_account_secret_id     = module.vault_gru.acme_account_secret_id
  oci_certificate_name           = module.certificates_vcp.certificate_names.production
  oci_secondary_certificate_name = module.certificates_gru.certificate_names.production
  oci_secondary_region           = local.regions.gru
  certificate_domain             = "www.ocipizza.com.br"
  acme_email                     = var.operations_contact_email
  acme_directory_url             = var.acme_directory_url
}

module "functions_staging_vcp" {
  source = "./functions"

  providers = {
    oci = oci.vcp
  }

  compartment_id                 = var.compartment_id
  region_key                     = "vcp"
  function_env                   = "staging"
  subnet_ids                     = [module.vcn_services_vcp.subnet_ids.services]
  oci_dns_zone_id                = module.dns_public.zone_id
  oci_acme_account_secret_id     = module.vault_gru.acme_staging_account_secret_id
  oci_certificate_name           = module.certificates_vcp.certificate_names.staging
  oci_secondary_certificate_name = module.certificates_gru.certificate_names.staging
  oci_secondary_region           = local.regions.gru
  certificate_domain             = "homol.ocipizza.com.br"
  acme_email                     = var.operations_contact_email
  acme_directory_url             = var.acme_staging_directory_url
}

# Ciclo de vida dos certificados públicos de produção e staging armazenados
# no OCI Certificates em Vinhedo.
module "certificates_vcp" {
  source = "./certificates"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region         = local.regions.vcp
  region_key     = "vcp"
}

# Zona DNS privada regional acessível pelas VCNs da aplicação em Vinhedo.
module "dns_private_vcp" {
  source = "./dns/private-zone"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"

  vcn_ids = {
    firewall = module.vcn_firewall_vcp.vcn_id
    oke      = module.vcn_oke_vcp.vcn_id
    db       = module.vcn_db_vcp.vcn_id
    services = module.vcn_services_vcp.vcn_id
  }

  mysql_endpoints = {
    gru   = module.mysql_gru.endpoint.ip
    vcp   = module.mysql_vcp.endpoint.ip
    write = module.mysql_gru.endpoint.ip
    read  = module.mysql_vcp.endpoint.ip
  }

  redis_fqdns = {
    gru   = module.oci_cache_gru.primary_fqdn
    vcp   = module.oci_cache_vcp.primary_fqdn
    write = module.oci_cache_gru.primary_fqdn
    read  = module.oci_cache_vcp.primary_fqdn
  }

  queue_messages_endpoints = {
    gru = module.queue_gru.messages_endpoint
    vcp = module.queue_vcp.messages_endpoint
  }

}

# IP público reservado para o Load Balancer de produção em VCP.
module "public_ip_load_balancer_vcp" {
  source = "./public-ip"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"
}

# IP público reservado para o Load Balancer de homologação em VCP.
module "public_ip_load_balancer_homol_vcp" {
  source = "./public-ip"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"
  environment    = "homol"
}

# Cluster OCI Cache secondary em Vinhedo. Os dados são replicados de forma
# assíncrona a partir do cluster primary de São Paulo e permanecem read-only.
module "oci_cache_vcp" {
  source = "./oci-cache"

  providers = {
    oci = oci.vcp
  }

  compartment_id     = var.compartment_id
  region             = local.regions.vcp
  region_key         = "vcp"
  vault_region       = local.regions.gru
  vault_scripts_path = abspath("${path.root}/vault/scripts")
  vcn_id             = module.vcn_services_vcp.vcn_id
  subnet_id          = module.vcn_services_vcp.subnet_ids.services
  primary_cluster_id = module.oci_cache_gru.cluster_id

  depends_on = [module.vault_gru]
}

# Grupo e logs dos microsserviços e OCI Functions em Vinhedo.
module "logging_vcp" {
  source = "./logging"

  providers = {
    oci = oci.vcp
  }

  compartment_id       = var.compartment_id
  region_key           = "vcp"
  enable_functions_log = true
  functions_application_ids = [
    module.functions_vcp.application_id,
    module.functions_staging_vcp.application_id
  ]
  functions_log_names = [
    "log-fn-certificate-renewer-production",
    "log-fn-certificate-renewer-staging"
  ]
}

# Email Delivery temporariamente desativado. Para reativar, restaure este
# módulo e os registros DKIM comentados em dns.tf.
# module "email_delivery_vcp" {
#   source = "./email-delivery"
#
#   providers = {
#     oci = oci.vcp
#   }
#
#   compartment_id = var.compartment_id
#   region_key      = "vcp"
# }

# Fila OCI Queue de notificações em Vinhedo.
module "queue_vcp" {
  source = "./queue"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
}

# DRG regional e attachments das VCNs de Vinhedo.
module "drg_vcp" {
  source = "./drg"

  providers = {
    oci = oci.vcp
  }

  compartment_id               = var.compartment_id
  region_key                   = "vcp"
  firewall_trust_private_ip_id = module.compute_firewall_1_vcp.trust_private_ip_id
  nlb_private_ip_id            = module.nlb_firewall_vcp.private_ip_id
  vcn_ids = {
    firewall = module.vcn_firewall_vcp.vcn_id
    oke      = module.vcn_oke_vcp.vcn_id
    db       = module.vcn_db_vcp.vcn_id
    services = module.vcn_services_vcp.vcn_id
  }
}

# Compute Firewall 1 em Vinhedo, com uma VNIC privada.
module "compute_firewall_1_vcp" {
  source = "./compute-firewall"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"
  subnet_ids     = module.vcn_firewall_vcp.subnet_ids
  ssh_public_key = local.ssh_public_keys.firewall
}

# Segundo Compute Firewall em Vinhedo, usado como backend do NLB.
module "compute_firewall_2_vcp" {
  source = "./compute-firewall"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"
  firewall_index = 2
  subnet_ids     = module.vcn_firewall_vcp.subnet_ids
  ssh_public_key = local.ssh_public_keys.firewall
}

# NLB privado que distribui o tráfego TCP para os dois firewalls de VCP.
module "nlb_firewall_vcp" {
  source = "./nlb"

  providers = {
    oci = oci.vcp
  }

  compartment_id = var.compartment_id
  region_key     = "vcp"
  subnet_id      = module.vcn_firewall_vcp.subnet_ids.nlb
  firewall_ips = [
    module.compute_firewall_1_vcp.trust_private_ip,
    module.compute_firewall_2_vcp.trust_private_ip
  ]
}
