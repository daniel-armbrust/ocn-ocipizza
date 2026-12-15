#
# devops/user-service/locals.tf
#

locals {
  build_source_name          = "ocipizza-source"
  build_spec_file            = "services/user-service/build_spec.yaml"
  output_artifact_name       = "user-service-image"
  manifest_homol_gru_name    = "user-service-manifest-homol-gru"
  manifest_prod_gru_name     = "user-service-manifest-prod-gru"
  deploy_pipeline_homol_name = "deploy-user-service-homol"
  deploy_pipeline_prod_name  = "deploy-user-service-prod"
}
