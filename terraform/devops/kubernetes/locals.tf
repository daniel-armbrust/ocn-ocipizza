#
# terraform/devops/kubernetes/locals.tf
#

locals {
  build_source_name = "ocipizza-source"

  build_pipeline_parameter_descriptions = {
    CLUSTER_ID                                           = "OCID do cluster OKE que receberá o OCI Native Ingress Controller."
    OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID      = "OCID do compartment onde o Load Balancer criado pelo Ingress Controller será provisionado."
    OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID           = "OCID da sub-rede onde o Load Balancer do Ingress Controller será criado."
    OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID        = "OCID do endereço IPv4 público reservado para o Load Balancer."
    OCI_NATIVE_INGRESS_POLICY                            = "Política de distribuição de tráfego do Load Balancer."
    OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT                = "Porta HTTP que será publicada pelo listener do Load Balancer."
    OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT  = "Tempo, em segundos, até o listener encerrar uma conexão HTTP ociosa."
    OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS = "Intervalo, em milissegundos, entre verificações de saúde dos backends."
    OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS  = "Tempo máximo, em milissegundos, de cada verificação de saúde."
    OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES               = "Quantidade de falhas consecutivas antes de marcar um backend como indisponível."
    OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS                = "Largura de banda mínima do Load Balancer, em Mbps."
    OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS                = "Largura de banda máxima do Load Balancer, em Mbps."
    OCI_AUTH_MODE                                        = "Método de autenticação do OCI CLI para acessar o cluster OKE."
    OCI_NATIVE_INGRESS_AUTH_TYPE                         = "Tipo de autenticação usado pelo chart do OCI Native Ingress Controller."
  }

  build_pipeline_parameters = flatten([
    for target, config in var.ingress_targets : [
      for suffix, value in {
        CLUSTER_ID                                           = config.cluster_id
        OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID      = config.oci_native_ingress_load_balancer_compartment_id
        OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID           = config.oci_native_ingress_load_balancer_subnet_id
        OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID        = config.oci_native_ingress_reserved_public_address_id
        OCI_NATIVE_INGRESS_POLICY                            = config.oci_native_ingress_policy
        OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT                = config.oci_native_ingress_http_listener_port
        OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT  = config.oci_native_ingress_listener_connection_idle_timeout
        OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS = config.oci_native_ingress_healthcheck_interval_milliseconds
        OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS  = config.oci_native_ingress_healthcheck_timeout_milliseconds
        OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES               = config.oci_native_ingress_healthcheck_retries
        OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS                = config.oci_native_ingress_min_bandwidth_mbps
        OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS                = config.oci_native_ingress_max_bandwidth_mbps
        OCI_AUTH_MODE                                        = config.oci_auth_mode
        OCI_NATIVE_INGRESS_AUTH_TYPE                         = config.oci_native_ingress_auth_type
        } : {
        name          = "OKE_INGRESS_${target}_${suffix}"
        default_value = value
        description   = local.build_pipeline_parameter_descriptions[suffix]
      }
    ]
  ])
}
