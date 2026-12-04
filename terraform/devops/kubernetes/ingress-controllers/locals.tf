# devops/kubernetes/ingress-controllers/locals.tf

locals {
  build_source_name = "ocipizza-source"
  build_spec_files = {
    prod  = "kubernetes/ingress-controllers/oci-native-ingress/build_spec_prod.yaml"
    homol = "kubernetes/ingress-controllers/oci-native-ingress/build_spec_homol.yaml"
  }

  ingress_pipeline_parameters_by_target = {
    for target, config in var.ingress_targets : target => [
      for suffix, value in {
        CLUSTER_ID                        = config.cluster_id
        OCI_REGION                        = config.oci_region
        LOAD_BALANCER_COMPARTMENT_ID      = config.load_balancer_compartment_id
        LOAD_BALANCER_SUBNET_ID           = config.load_balancer_subnet_id
        RESERVED_PUBLIC_ADDRESS_ID        = config.reserved_public_address_id
        DEPLOYMENT_ENVIRONMENT            = config.deployment_environment
        REGION_KEY                        = config.region_key
        KUBERNETES_NAMESPACE              = config.kubernetes_namespace
        INGRESS_HOST                      = config.ingress_host
        INGRESS_CLASS_NAME                = config.ingress_class_name
        INGRESS_CLASS_PARAMETERS_NAME     = config.ingress_class_parameters_name
        POLICY                            = config.ingress_policy
        HTTP_LISTENER_PORT                = config.http_listener_port
        LISTENER_CONNECTION_IDLE_TIMEOUT  = config.listener_connection_idle_timeout
        HEALTHCHECK_INTERVAL_MILLISECONDS = config.healthcheck_interval_milliseconds
        HEALTHCHECK_TIMEOUT_MILLISECONDS  = config.healthcheck_timeout_milliseconds
        HEALTHCHECK_RETRIES               = config.healthcheck_retries
        MIN_BANDWIDTH_MBPS                = config.min_bandwidth_mbps
        MAX_BANDWIDTH_MBPS                = config.max_bandwidth_mbps
        OCI_AUTH_MODE                     = config.oci_auth_mode
        AUTH_TYPE                         = config.controller_auth_type
        } : {
        name          = "OKE_INGRESS_${target}_${suffix}"
        default_value = value
        description   = "Parâmetro ${suffix} do destino ${target}."
      }
    ]
  }

  # A pipeline única expõe os parâmetros dos quatro destinos.
  ingress_pipeline_parameters = flatten(values(local.ingress_pipeline_parameters_by_target))
}
