#
# devops/admin-service/locals.tf
#

locals {
  build_pipeline_name        = "admin-service"
  build_source_name          = "ocipizza-source"
  build_spec_file            = "services/admin-service/build_spec.yaml"
  output_artifact_name       = "admin-service-image"
  manifest_homol_gru_name    = "admin-service-manifest-homol-gru"
  manifest_homol_vcp_name    = "admin-service-manifest-homol-vcp"
  manifest_prod_gru_name     = "admin-service-manifest-prod-gru"
  manifest_prod_vcp_name     = "admin-service-manifest-prod-vcp"
  deploy_pipeline_homol_name = "admin-service-deploy-homol"
  deploy_pipeline_prod_name  = "admin-service-deploy-prod"
}
