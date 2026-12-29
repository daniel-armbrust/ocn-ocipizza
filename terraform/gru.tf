#
# gru.tf
#

# VCN-FIREWALL em São Paulo.
module "vcn_firewall_gru" {
  source = "./vcn-firewall"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
  drg_id         = module.drg_gru.drg_id
}

# VCN-OKE em São Paulo.
module "vcn_oke_gru" {
  source = "./vcn-oke"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
  drg_id         = module.drg_gru.drg_id
}

# Cluster OKE Basic em São Paulo com Flannel e Managed Nodes. Somente um dos
# módulos OKE desta região deve permanecer habilitado por vez.
module "oke_gru" {
  source = "./oke/basic-flannel"

  providers = {
    oci = oci.gru
  }

  compartment_id          = var.compartment_id
  region_key              = "gru"
  vcn_id                  = module.vcn_oke_gru.vcn_id
  load_balancer_subnet_id = module.vcn_oke_gru.subnet_ids.loadbalancer
  kube_api_subnet_id      = module.vcn_oke_gru.subnet_ids.kube_api
  worker_subnet_id        = module.vcn_oke_gru.subnet_ids.worker_nodes
  ssh_public_key          = local.ssh_public_keys.oke
}

# OCI Bastion na subnet do endpoint privado do Kubernetes API em GRU.
module "bastion_kube_api_gru" {
  source = "./bastion"

  providers = {
    oci = oci.gru
  }

  compartment_id            = var.compartment_id
  target_subnet_id          = module.vcn_oke_gru.subnet_ids.kube_api
  kubernetes_api_private_ip = module.oke_gru.private_endpoint_ip
  ssh_public_key            = local.ssh_public_keys.bastion
  target_port               = 6443

  depends_on = [module.oke_gru]
}

# Cluster OKE Enhanced em São Paulo com OCI VCN-Native Pod Networking e
# Virtual Nodes. O módulo será implementado posteriormente. Para usá-lo,
# comente o módulo Basic acima e descomente este bloco.
# module "oke_gru" {
#   source = "./oke/enhanced-virtual-nodes"
#
#   providers = {
#     oci = oci.gru
#   }
#
#   compartment_id          = var.compartment_id
#   region_key              = "gru"
#   vcn_id                  = module.vcn_oke_gru.vcn_id
#   load_balancer_subnet_id = module.vcn_oke_gru.subnet_ids.loadbalancer
#   kube_api_subnet_id      = module.vcn_oke_gru.subnet_ids.kube_api
#   worker_subnet_id        = module.vcn_oke_gru.subnet_ids.worker_nodes
#   pod_subnet_id           = module.vcn_oke_gru.subnet_ids.pods
# }

# VCN-DB em São Paulo.
module "vcn_db_gru" {
  source = "./vcn-db"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
  drg_id         = module.drg_gru.drg_id
}

# MySQL primary em São Paulo. O DB System standalone recebe escritas e é a
# origem da replicação assíncrona para Vinhedo.
module "mysql_gru" {
  source = "./mysql"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
  subnet_id      = module.vcn_db_gru.subnet_ids.mysql
  admin_username = module.vault_gru.mysql_credentials.admin_username
  admin_password = module.vault_gru.mysql_credentials.admin_password
}

# VCN-SERVICES em São Paulo.
module "vcn_services_gru" {
  source = "./vcn-services"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
  drg_id         = module.drg_gru.drg_id
}

# Política WAF regional que bloqueia o endpoint público /health em GRU.
module "waf_gru" {
  source = "./waf"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
}

# Application de produção do OCI Functions executada na subnet privada da
# VCN-SERVICES em São Paulo. A Application de staging é criada separadamente.
module "functions_certificate_renewer_production_gru" {
  source = "./functions"

  providers = {
    oci = oci.gru
  }

  compartment_id                 = var.compartment_id
  region_key                     = "gru"
  function_env                   = "production"
  subnet_ids                     = [module.vcn_services_gru.subnet_ids.services]
  oci_dns_zone_id                = module.dns_public.zone_id
  oci_acme_account_secret_id     = module.vault_gru.acme_account_secret_id
  oci_certificate_name           = module.certificates_gru.certificate_names.production
  oci_secondary_certificate_name = module.certificates_vcp.certificate_names.production
  oci_secondary_region           = local.regions.vcp
  certificate_domain             = "www.ocipizza.com.br"
  acme_email                     = var.operations_contact_email
  acme_directory_url             = var.acme_directory_url
}

module "functions_certificate_renewer_staging_gru" {
  source = "./functions"

  providers = {
    oci = oci.gru
  }

  compartment_id                 = var.compartment_id
  region_key                     = "gru"
  function_env                   = "staging"
  subnet_ids                     = [module.vcn_services_gru.subnet_ids.services]
  oci_dns_zone_id                = module.dns_public.zone_id
  oci_acme_account_secret_id     = module.vault_gru.acme_staging_account_secret_id
  oci_certificate_name           = module.certificates_gru.certificate_names.staging
  oci_secondary_certificate_name = module.certificates_vcp.certificate_names.staging
  oci_secondary_region           = local.regions.vcp
  certificate_domain             = "homol.ocipizza.com.br"
  acme_email                     = var.operations_contact_email
  acme_directory_url             = var.acme_staging_directory_url
}

# Registra a limpeza dos schedules criados pelo pipeline das Functions.
module "resource_scheduler_gru" {
  source = "./resource-scheduler"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region         = local.regions.gru

  schedule_names = {
    production = "sched-fn-certificate-renewer-production"
    staging    = "sched-fn-certificate-renewer-staging"
  }

  depends_on = [
    module.functions_certificate_renewer_production_gru,
    module.functions_certificate_renewer_staging_gru,
  ]
}

# Ciclo de vida dos certificados públicos de produção e staging armazenados
# no OCI Certificates em São Paulo.
module "certificates_gru" {
  source = "./certificates"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region         = local.regions.gru
  region_key     = "gru"
}

# Zona DNS pública global da aplicação OCI Pizza.
module "dns_public" {
  source = "./dns/public-zone"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id

  # Email Delivery está desativado. Ao reativar os módulos regionais, restaure:
  # gru = module.email_delivery_gru.dkim_record
  # vcp = module.email_delivery_vcp.dkim_record
  email_dkim_records = {}

  load_balancer_public_ips = {
    gru       = module.public_ip_load_balancer_gru.public_ip_address
    homol_gru = module.public_ip_load_balancer_homol_gru.public_ip_address
    vcp       = module.public_ip_load_balancer_vcp.public_ip_address
    homol_vcp = module.public_ip_load_balancer_homol_vcp.public_ip_address
  }
}

# Steering Policies públicas. Inicialmente, cada domínio possui somente o
# Load Balancer correspondente de GRU como destino elegível.
module "traffic_management_gru" {
  source = "./traffic-management"

  providers = {
    oci = oci.gru
  }

  compartment_id           = var.compartment_id
  public_zone_id           = module.dns_public.zone_id
  production_gru_public_ip = module.public_ip_load_balancer_gru.public_ip_address
  staging_gru_public_ip    = module.public_ip_load_balancer_homol_gru.public_ip_address
  production_domain        = "www.ocipizza.com.br"
  staging_domain           = "homol.ocipizza.com.br"
}

# VCN isolada que simula a origem do ambiente on-premises em GRU.
# module "vcn_onpremises_gru" {
#   source = "./vcn-onpremises"

#   providers = {
#     oci = oci.gru
#   }

#   compartment_id = var.compartment_id
# }

# Zona DNS privada regional acessível pelas VCNs da aplicação em São Paulo.
module "dns_private_gru" {
  source = "./dns/private-zone"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"

  vcn_ids = {
    firewall = module.vcn_firewall_gru.vcn_id
    oke      = module.vcn_oke_gru.vcn_id
    db       = module.vcn_db_gru.vcn_id
    services = module.vcn_services_gru.vcn_id
  }

  mysql_endpoints = {
    gru   = module.mysql_gru.endpoint.ip
    vcp   = module.mysql_vcp.endpoint.ip
    write = module.mysql_gru.endpoint.ip
    read  = module.mysql_gru.endpoint.ip
  }

  redis_fqdns = {
    gru   = module.oci_cache_gru.primary_fqdn
    vcp   = module.oci_cache_vcp.primary_fqdn
    write = module.oci_cache_gru.primary_fqdn
    read  = module.oci_cache_gru.primary_fqdn
  }

  queue_messages_endpoints = {
    gru = module.queue_gru.messages_endpoint
    vcp = module.queue_vcp.messages_endpoint
  }

}

# Cluster OCI Cache primary em São Paulo. Este é o único cluster que aceita
# operações de escrita na topologia active-passive.
module "oci_cache_gru" {
  source = "./oci-cache"

  providers = {
    oci = oci.gru
  }

  compartment_id     = var.compartment_id
  region             = local.regions.gru
  region_key         = "gru"
  vault_region       = local.regions.gru
  vault_scripts_path = abspath("${path.root}/vault/scripts")
  vcn_id             = module.vcn_services_gru.vcn_id
  subnet_id          = module.vcn_services_gru.subnet_ids.services

  depends_on = [module.vault_gru]
}

# Grupo e logs dos microsserviços, OCI DevOps e OCI Functions em São Paulo.
module "logging_gru" {
  source = "./logging"

  providers = {
    oci = oci.gru
  }

  compartment_id       = var.compartment_id
  region_key           = "gru"
  enable_devops_log    = true
  devops_project_id    = module.devops_gru.project_id
  enable_functions_log = true
  functions_application_ids = [
    module.functions_certificate_renewer_production_gru.application_id,
    module.functions_certificate_renewer_staging_gru.application_id
  ]
  functions_log_names = [
    "log-fn-certificate-renewer-production",
    "log-fn-certificate-renewer-staging"
  ]
}

# Tabelas NoSQL da aplicação em GRU com réplicas Global Active em VCP.
module "nosql_tables" {
  source = "./nosql"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
}

# Bucket privado de imagens em GRU, com réplica regional em VCP.
module "objectstorage_buckets" {
  source = "./objectstorage"

  providers = {
    oci     = oci.gru
    oci.vcp = oci.vcp
  }

  compartment_id          = var.compartment_id
  objectstorage_namespace = data.oci_objectstorage_namespace.ocipizza.namespace
}

# IP público reservado para o Load Balancer de produção em GRU.
module "public_ip_load_balancer_gru" {
  source = "./public-ip"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
}

# IP público reservado para o Load Balancer de homologação em GRU.
module "public_ip_load_balancer_homol_gru" {
  source = "./public-ip"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
  environment    = "homol"
}

# Email Delivery temporariamente desativado. Para reativar, restaure este
# módulo e os registros DKIM comentados em dns.tf.
# module "email_delivery_gru" {
#   source = "./email-delivery"
#
#   providers = {
#     oci = oci.gru
#   }
#
#   compartment_id = var.compartment_id
#   region_key      = "gru"
# }

# Fila OCI Queue de notificações em São Paulo.
module "queue_gru" {
  source = "./queue"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
}

# Topic e assinatura de e-mail usados pelo OCI DevOps em São Paulo.
module "notifications_gru" {
  source = "./notifications"

  providers = {
    oci = oci.gru
  }

  compartment_id     = var.compartment_id
  notification_email = var.operations_contact_email
}

# Vault, chave e Secrets persistentes usados pela aplicação e pelas automações
# do OCI Pizza em São Paulo.
module "vault_gru" {
  source = "./vault"

  providers = {
    oci = oci.gru
  }

  compartment_id             = var.compartment_id
  region                     = local.regions.gru
  acme_directory_url         = var.acme_directory_url
  acme_staging_directory_url = var.acme_staging_directory_url
  github_pat                 = var.github_pat
  ocir_username              = var.ocir_username
  ocir_auth_token            = var.ocir_auth_token
}

# Repositórios privados de imagens no OCI Container Registry de São Paulo.
module "ocir_gru" {
  source = "./ocir"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
}

# Repositório Generic dos manifests Kubernetes renderizados para São Paulo.
module "artifact_registry_gru" {
  source = "./artifact-registry"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
}

# Projeto OCI DevOps e conexão externa com o GitHub em São Paulo.
module "devops_gru" {
  source = "./devops"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id

  mysql_primary_db_system_id                    = module.mysql_gru.db_system_id
  mysql_secondary_db_system_id                  = module.mysql_vcp.db_system_id
  mysql_primary_host                            = module.mysql_gru.endpoint.ip
  mysql_admin_credentials_secret_id             = module.vault_gru.mysql_admin_credentials_secret_id
  mysql_replication_credentials_secret_id       = module.vault_gru.mysql_replication_credentials_secret_id
  
  user_service_database_credentials_secret_id   = module.vault_gru.user_service_database_credentials_secret_id
  user_service_jwt_private_key_secret_id_gru    = module.vault_gru.user_service_jwt_private_key_secret_ids["prod"]
  
  notification_topic_id                         = module.notifications_gru.topic_id
  notification_queue_id_gru                     = module.queue_gru.queue_id
  
  github_pat_secret_id                          = module.vault_gru.github_pat_secret_id
  private_subnet_id                             = module.vcn_services_gru.subnet_ids.services
  objectstorage_namespace                       = data.oci_objectstorage_namespace.ocipizza.namespace
  manifest_repository_id                        = module.artifact_registry_gru.repository_id
  frontend_service_container_repository_url     = module.ocir_gru.frontend_service_repository_url
  vault_id                                      = module.vault_gru.vault_id

  certificate_renewer_production_application_id = module.functions_certificate_renewer_production_gru.application_id
  certificate_renewer_staging_application_id    = module.functions_certificate_renewer_staging_gru.application_id
  certificate_renewer_region                    = local.regions.gru

  oci_auth_mode                                 = var.oci_auth_mode
  
  kubernetes_ingress_targets                    = local.kubernetes_ingress_targets
  oke_gru_cluster_id                            = module.oke_gru.cluster_id
  oke_vcp_cluster_id                            = module.oke_vcp.cluster_id
  oke_gru_deploy_environment_subnet_id = module.vcn_services_gru.subnet_ids.services
  oke_vcp_deploy_environment_subnet_id = module.vcn_services_vcp.subnet_ids.services

  admin_service_log_id_gru        = module.logging_gru.log_ids["log-admin-service"]
  frontend_service_log_id_gru     = module.logging_gru.log_ids["log-frontend-service"]
  chatbot_service_log_id_gru      = module.logging_gru.log_ids["log-chatbot-service"]
  delivery_service_log_id_gru     = module.logging_gru.log_ids["log-delivery-service"]
  notification_service_log_id_gru = module.logging_gru.log_ids["log-notification-service"]
  order_service_log_id_gru        = module.logging_gru.log_ids["log-order-service"]
  pizza_service_log_id_gru        = module.logging_gru.log_ids["log-pizza-service"]
  user_service_log_id_gru         = module.logging_gru.log_ids["log-user-service"]

  depends_on = [
    oci_identity_policy.ocipizza_devops,
    module.ocir_gru,
  ]
}

# DRG regional e attachments das VCNs de São Paulo.
module "drg_gru" {
  source = "./drg"

  providers = {
    oci = oci.gru
  }

  compartment_id               = var.compartment_id
  region_key                   = "gru"
  firewall_trust_private_ip_id = module.compute_firewall_1_gru.trust_private_ip_id
  nlb_private_ip_id            = module.nlb_firewall_gru.private_ip_id
  vcn_ids = {
    firewall = module.vcn_firewall_gru.vcn_id
    oke      = module.vcn_oke_gru.vcn_id
    db       = module.vcn_db_gru.vcn_id
    services = module.vcn_services_gru.vcn_id
  }
}

# Compute Firewall 1 em São Paulo, com uma VNIC privada.
module "compute_firewall_1_gru" {
  source = "./compute-firewall"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
  subnet_ids     = module.vcn_firewall_gru.subnet_ids
  ssh_public_key = local.ssh_public_keys.firewall
}

# Segundo Compute Firewall em São Paulo, usado como backend do NLB.
module "compute_firewall_2_gru" {
  source = "./compute-firewall"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
  firewall_index = 2
  subnet_ids     = module.vcn_firewall_gru.subnet_ids
  ssh_public_key = local.ssh_public_keys.firewall
}

# NLB privado que distribui o tráfego TCP para os dois firewalls de GRU.
module "nlb_firewall_gru" {
  source = "./nlb"

  providers = {
    oci = oci.gru
  }

  compartment_id = var.compartment_id
  region_key     = "gru"
  subnet_id      = module.vcn_firewall_gru.subnet_ids.nlb
  firewall_ips = [
    module.compute_firewall_1_gru.trust_private_ip,
    module.compute_firewall_2_gru.trust_private_ip
  ]
}
