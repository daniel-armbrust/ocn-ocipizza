#
# devops/user-service/locals.tf
#

locals {
  build_pipeline_name     = "user-service"
  build_source_name       = "ocipizza-source"
  build_spec_file         = "services/user-service/build_spec.yaml"
  output_artifact_name    = "user-service-image"
  manifest_homol_gru_name = "user-service-manifest-homol-gru"
  manifest_homol_vcp_name = "user-service-manifest-homol-vcp"
  manifest_prod_gru_name  = "user-service-manifest-prod-gru"
  manifest_prod_vcp_name  = "user-service-manifest-prod-vcp"
}
