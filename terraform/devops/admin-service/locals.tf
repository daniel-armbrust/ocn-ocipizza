#
# devops/admin-service/locals.tf
#

locals {
  build_source_name          = "ocipizza-source"
  build_spec_file            = "services/admin-service/build_spec.yaml"
  output_artifact_name       = "admin-service-image"
  manifest_homol_gru_name    = "admin-service-manifest-homol-gru"
  manifest_prod_gru_name     = "admin-service-manifest-prod-gru"
  deploy_pipeline_homol_name = "deploy-admin-service-homol"
  deploy_pipeline_prod_name  = "deploy-admin-service-prod"
}
