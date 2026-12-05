#
# terraform/devops/kubernetes/locals.tf
#

locals {
  build_source_name = "ocipizza-source"

  build_pipeline_parameters = flatten([
    for target, config in var.ingress_targets : [
      for suffix, value in {
        CLUSTER_ID                                           = config.cluster_id
        OCI_REGION                                           = config.oci_region
        OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID      = config.oci_native_ingress_load_balancer_compartment_id
        OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID           = config.oci_native_ingress_load_balancer_subnet_id
        OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID        = config.oci_native_ingress_reserved_public_address_id
        DEPLOYMENT_ENVIRONMENT                               = config.deployment_environment
        REGION_KEY                                           = config.region_key
        KUBERNETES_NAMESPACE                                 = config.kubernetes_namespace
        OCI_NATIVE_INGRESS_HOST                              = config.oci_native_ingress_host
        OCI_NATIVE_INGRESS_CLASS_NAME                        = config.oci_native_ingress_class_name
        OCI_NATIVE_INGRESS_CLASS_PARAMETERS_NAME             = config.oci_native_ingress_class_parameters_name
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
        description   = "Parâmetro ${suffix} do destino ${target}."
      }
    ]
  ])
}
