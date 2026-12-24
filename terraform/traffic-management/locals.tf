#
# traffic-management/locals.tf
#

locals {
  # Domínios públicos que recebem tráfego por Steering Policy.
  policies = {
    production = {
      display_name = "steering-ocipizza-production"
      domain_name  = var.production_domain
      answer_name  = "load-balancer-production-gru"
      pool         = "gru"
      rdata        = var.production_gru_public_ip
    }

    staging = {
      display_name = "steering-ocipizza-staging"
      domain_name  = var.staging_domain
      answer_name  = "load-balancer-staging-gru"
      pool         = "gru"
      rdata        = var.staging_gru_public_ip
    }
  }
}
