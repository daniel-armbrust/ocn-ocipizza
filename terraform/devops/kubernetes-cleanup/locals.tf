#
# devops/kubernetes-cleanup/locals.tf
#

locals {
  build_source_name = "ocipizza-source"

  cleanup_pipeline_parameters = flatten([
    for target, config in var.ingress_targets : [
      for suffix, value in {
        CLUSTER_ID             = config.cluster_id
        OCI_REGION             = config.oci_region
        DEPLOYMENT_ENVIRONMENT = config.deployment_environment
        REGION_KEY             = config.region_key
        KUBERNETES_NAMESPACE   = config.kubernetes_namespace
        OCI_AUTH_MODE          = config.oci_auth_mode
        } : {
        name          = "OKE_INGRESS_${target}_${suffix}"
        default_value = value
        description   = "Parâmetro ${suffix} do destino ${target}."
      }
    ]
  ])
}
