#
# devops/pizza-service/locals.tf
#

locals {
  build_pipeline_name  = "pizza-service"
  build_source_name    = "ocipizza-source"
  build_spec_file      = "services/pizza-service/build_spec.yaml"
  output_artifact_name = "pizza-service-image"

  manifest_homol_gru_name = "pizza-service-manifest-homol-gru"
  manifest_homol_vcp_name = "pizza-service-manifest-homol-vcp"
  manifest_prod_gru_name  = "pizza-service-manifest-prod-gru"
  manifest_prod_vcp_name  = "pizza-service-manifest-prod-vcp"
}
