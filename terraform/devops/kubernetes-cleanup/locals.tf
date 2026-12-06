#
# devops/kubernetes-cleanup/locals.tf
#

locals {
  build_source_name = "ocipizza-source"

  cleanup_pipeline_parameters = flatten([
    for target, config in var.ingress_targets : [
      for suffix, value in {
        CLUSTER_ID    = config.cluster_id
        OCI_REGION    = config.oci_region
        OCI_AUTH_MODE = config.oci_auth_mode
        } : {
        name          = "OKE_INGRESS_${target}_${suffix}"
        default_value = value
        description   = "Parâmetro ${suffix} do destino ${target}."
      }
    ]
  ])
}
