#
# devops/kubernetes-cleanup/locals.tf
#

locals {
  build_source_name = "ocipizza-source"

  cleanup_parameter_descriptions = {
    CLUSTER_ID    = "OCID do cluster OKE onde os recursos Kubernetes serão removidos."
    OCI_AUTH_MODE = "Método de autenticação do OCI CLI para acessar o cluster OKE."
  }

  cleanup_pipeline_parameters = flatten([
    for target, config in var.ingress_targets : [
      for suffix, value in {
        CLUSTER_ID    = config.cluster_id
        OCI_AUTH_MODE = config.oci_auth_mode
        } : {
        name          = "OKE_INGRESS_${target}_${suffix}"
        default_value = value
        description   = local.cleanup_parameter_descriptions[suffix]
      }
    ]
  ])
}
