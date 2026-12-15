#
# devops/frontend-service/locals.tf
#

locals {
  build_source_name          = "ocipizza-source"
  build_spec_file            = "services/frontend-service/build_spec.yaml"
  output_artifact_name       = "frontend-service-image"
  manifest_homol_gru_name    = "frontend-service-manifest-homol-gru"
  manifest_prod_gru_name     = "frontend-service-manifest-prod-gru"
  deploy_pipeline_homol_name = "deploy-frontend-service-homol"
  deploy_pipeline_prod_name  = "deploy-frontend-service-prod"
}
