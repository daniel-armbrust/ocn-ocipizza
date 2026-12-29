#
# devops/ocipizza-pipeline/locals.tf
#

locals {
  pipeline_name = "ocipizza-pipeline"

  kubernetes_parameter_descriptions = {
    CLUSTER_ID                                           = "OCID do cluster OKE que será configurado."
    OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID      = "OCID do compartment onde o Load Balancer será criado."
    OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID           = "OCID da sub-rede usada pelo Load Balancer."
    OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID        = "OCID do endereço público reservado do Load Balancer."
    OCI_NATIVE_INGRESS_POLICY                            = "Política de distribuição de tráfego do Load Balancer."
    OCI_NATIVE_INGRESS_WAF_POLICY_OCID                   = "OCID da política WAF regional aplicada ao Load Balancer."
    OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT                = "Porta HTTP publicada pelo Load Balancer."
    OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT  = "Tempo de inatividade do listener, em segundos."
    OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS = "Intervalo do health check, em milissegundos."
    OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS  = "Timeout do health check, em milissegundos."
    OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES               = "Quantidade de tentativas do health check."
    OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS                = "Largura de banda mínima do Load Balancer."
    OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS                = "Largura de banda máxima do Load Balancer."
    OCI_AUTH_MODE                                        = "Modo de autenticação usado pelo OCI CLI."
    OCI_NATIVE_INGRESS_AUTH_TYPE                         = "Tipo de autenticação do OCI Native Ingress Controller."
  }

  kubernetes_pipeline_parameter_values = {
    for target, config in var.ingress_targets : target => {
      CLUSTER_ID                                           = config.cluster_id
      OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID      = config.oci_native_ingress_load_balancer_compartment_id
      OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID           = config.oci_native_ingress_load_balancer_subnet_id
      OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID        = config.oci_native_ingress_reserved_public_address_id
      OCI_NATIVE_INGRESS_POLICY                            = config.oci_native_ingress_policy
      OCI_NATIVE_INGRESS_WAF_POLICY_OCID                   = config.oci_native_ingress_waf_policy_ocid
      OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT                = config.oci_native_ingress_http_listener_port
      OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT  = config.oci_native_ingress_listener_connection_idle_timeout
      OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS = config.oci_native_ingress_healthcheck_interval_milliseconds
      OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS  = config.oci_native_ingress_healthcheck_timeout_milliseconds
      OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES               = config.oci_native_ingress_healthcheck_retries
      OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS                = config.oci_native_ingress_min_bandwidth_mbps
      OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS                = config.oci_native_ingress_max_bandwidth_mbps
      OCI_AUTH_MODE                                        = config.oci_auth_mode
      OCI_NATIVE_INGRESS_AUTH_TYPE                         = config.oci_native_ingress_auth_type
    }
  }

  # O OCI DevOps trata os parâmetros como uma lista; a ordenação explícita
  # evita diffs artificiais quando o provider devolve a coleção ao Terraform.
  kubernetes_pipeline_parameters = flatten([
    for target in sort(keys(local.kubernetes_pipeline_parameter_values)) : [
      for suffix in sort(keys(local.kubernetes_pipeline_parameter_values[target])) : {
        name          = "OKE_INGRESS_${target}_${suffix}"
        default_value = local.kubernetes_pipeline_parameter_values[target][suffix]
        description   = local.kubernetes_parameter_descriptions[suffix]
      }
    ]
  ])
}
