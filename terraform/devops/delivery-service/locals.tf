#
# devops/delivery-service/locals.tf
#

locals {
  build_pipeline_name     = "delivery-service"
  build_source_name       = "ocipizza-source"
  build_spec_file         = "services/delivery-service/build_spec.yaml"
  output_artifact_name    = "delivery-service-image"
  manifest_homol_gru_name = "delivery-service-manifest-homol-gru"
  manifest_homol_vcp_name = "delivery-service-manifest-homol-vcp"
  manifest_prod_gru_name  = "delivery-service-manifest-prod-gru"
  manifest_prod_vcp_name  = "delivery-service-manifest-prod-vcp"
}
