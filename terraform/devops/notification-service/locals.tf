#
# devops/notification-service/locals.tf
#

locals {
  build_pipeline_name     = "notification-service"
  build_source_name       = "ocipizza-source"
  build_spec_file         = "services/notification-service/build_spec.yaml"
  output_artifact_name    = "notification-service-image"
  manifest_homol_gru_name = "notification-service-manifest-homol-gru"
  manifest_homol_vcp_name = "notification-service-manifest-homol-vcp"
  manifest_prod_gru_name  = "notification-service-manifest-prod-gru"
  manifest_prod_vcp_name  = "notification-service-manifest-prod-vcp"
}
