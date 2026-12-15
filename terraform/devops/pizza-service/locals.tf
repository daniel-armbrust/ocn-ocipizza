#
# devops/pizza-service/locals.tf
#

locals {
  build_source_name          = "ocipizza-source"
  build_spec_file            = "services/pizza-service/build_spec.yaml"
  output_artifact_name       = "pizza-service-image"
  manifest_homol_gru_name    = "pizza-service-manifest-homol-gru"
  manifest_prod_gru_name     = "pizza-service-manifest-prod-gru"
  deploy_pipeline_homol_name = "deploy-pizza-service-homol"
  deploy_pipeline_prod_name  = "deploy-pizza-service-prod"
}
