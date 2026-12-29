#
# locals.tf
#

locals {
  # Usa as chaves públicas locais quando não houver sobrescrita por TF_VAR.
  ssh_public_keys = {
    firewall = coalesce(var.firewall_ssh_public_key, file("${path.root}/keys/firewall.pub"))
    oke      = coalesce(var.oke_worker_ssh_public_key, file("${path.root}/keys/worker-nodes.pub"))
    bastion  = coalesce(var.bastion_ssh_public_key, file("${path.root}/keys/bastion.pub"))
  }

  # Regiões utilizadas pela composição multi-região da infraestrutura.
  regions = {
    gru = "sa-saopaulo-1"
    vcp = "sa-vinhedo-1"
  }

  # Configuração comum dos destinos Kubernetes usados pelos pipelines de
  # Ingress e cleanup. Mantê-la aqui evita sobrecarregar o módulo devops_gru
  # com detalhes específicos do OCI Native Ingress.
  kubernetes_ingress_targets = {
    GRU_PROD = {
      cluster_id                                           = module.oke_gru.cluster_id
      oci_native_ingress_load_balancer_compartment_id      = var.compartment_id
      oci_native_ingress_load_balancer_subnet_id           = module.vcn_oke_gru.subnet_ids.loadbalancer
      oci_native_ingress_reserved_public_address_id        = module.public_ip_load_balancer_gru.public_ip_id
      oci_native_ingress_policy                            = "LEAST_CONNECTIONS"
      oci_native_ingress_waf_policy_ocid                   = module.waf_gru.policy_id
      oci_native_ingress_http_listener_port                = "80"
      oci_native_ingress_listener_connection_idle_timeout  = "60"
      oci_native_ingress_healthcheck_interval_milliseconds = "10000"
      oci_native_ingress_healthcheck_timeout_milliseconds  = "3000"
      oci_native_ingress_healthcheck_retries               = "3"
      oci_native_ingress_min_bandwidth_mbps                = "10"
      oci_native_ingress_max_bandwidth_mbps                = "100"
      oci_auth_mode                                        = var.devops_oci_auth_mode
      oci_native_ingress_auth_type                         = "instance"
    }

    VCP_PROD = {
      cluster_id                                           = module.oke_vcp.cluster_id
      oci_native_ingress_load_balancer_compartment_id      = var.compartment_id
      oci_native_ingress_load_balancer_subnet_id           = module.vcn_oke_vcp.subnet_ids.loadbalancer
      oci_native_ingress_reserved_public_address_id        = module.public_ip_load_balancer_vcp.public_ip_id
      oci_native_ingress_policy                            = "LEAST_CONNECTIONS"
      oci_native_ingress_waf_policy_ocid                   = module.waf_vcp.policy_id
      oci_native_ingress_http_listener_port                = "80"
      oci_native_ingress_listener_connection_idle_timeout  = "60"
      oci_native_ingress_healthcheck_interval_milliseconds = "10000"
      oci_native_ingress_healthcheck_timeout_milliseconds  = "3000"
      oci_native_ingress_healthcheck_retries               = "3"
      oci_native_ingress_min_bandwidth_mbps                = "10"
      oci_native_ingress_max_bandwidth_mbps                = "100"
      oci_auth_mode                                        = var.devops_oci_auth_mode
      oci_native_ingress_auth_type                         = "instance"
    }

    GRU_HOMOL = {
      cluster_id                                           = module.oke_gru.cluster_id
      oci_native_ingress_load_balancer_compartment_id      = var.compartment_id
      oci_native_ingress_load_balancer_subnet_id           = module.vcn_oke_gru.subnet_ids.loadbalancer
      oci_native_ingress_reserved_public_address_id        = module.public_ip_load_balancer_homol_gru.public_ip_id
      oci_native_ingress_policy                            = "LEAST_CONNECTIONS"
      oci_native_ingress_waf_policy_ocid                   = module.waf_gru.policy_id
      oci_native_ingress_http_listener_port                = "80"
      oci_native_ingress_listener_connection_idle_timeout  = "60"
      oci_native_ingress_healthcheck_interval_milliseconds = "10000"
      oci_native_ingress_healthcheck_timeout_milliseconds  = "3000"
      oci_native_ingress_healthcheck_retries               = "3"
      oci_native_ingress_min_bandwidth_mbps                = "10"
      oci_native_ingress_max_bandwidth_mbps                = "100"
      oci_auth_mode                                        = var.devops_oci_auth_mode
      oci_native_ingress_auth_type                         = "instance"
    }

    VCP_HOMOL = {
      cluster_id                                           = module.oke_vcp.cluster_id
      oci_native_ingress_load_balancer_compartment_id      = var.compartment_id
      oci_native_ingress_load_balancer_subnet_id           = module.vcn_oke_vcp.subnet_ids.loadbalancer
      oci_native_ingress_reserved_public_address_id        = module.public_ip_load_balancer_homol_vcp.public_ip_id
      oci_native_ingress_policy                            = "LEAST_CONNECTIONS"
      oci_native_ingress_waf_policy_ocid                   = module.waf_vcp.policy_id
      oci_native_ingress_http_listener_port                = "80"
      oci_native_ingress_listener_connection_idle_timeout  = "60"
      oci_native_ingress_healthcheck_interval_milliseconds = "10000"
      oci_native_ingress_healthcheck_timeout_milliseconds  = "3000"
      oci_native_ingress_healthcheck_retries               = "3"
      oci_native_ingress_min_bandwidth_mbps                = "10"
      oci_native_ingress_max_bandwidth_mbps                = "100"
      oci_auth_mode                                        = var.devops_oci_auth_mode
      oci_native_ingress_auth_type                         = "instance"
    }
  }
}
