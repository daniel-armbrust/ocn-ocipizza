#
# devops/kubernetes-cleanup/locals.tf
#

locals {
  build_source_name = "ocipizza-source"

  cleanup_pipeline_parameters = flatten([
    for target, config in var.ingress_targets : [
      for suffix, value in {
        CLUSTER_ID    = config.cluster_id
        REGION_KEY    = config.region_key
        REGION_NAME   = config.region_name
        OCI_AUTH_MODE = config.oci_auth_mode
        } : {
        name          = "OKE_INGRESS_${target}_${suffix}"
        default_value = value
        description   = "Parâmetro ${suffix} do destino ${target}."
      }
    ]
  ])
}
