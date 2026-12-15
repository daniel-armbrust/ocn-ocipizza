#
# devops/delivery-service/locals.tf
#

locals {
  build_source_name          = "ocipizza-source"
  build_spec_file            = "services/delivery-service/build_spec.yaml"
  output_artifact_name       = "delivery-service-image"
  manifest_homol_gru_name    = "delivery-service-manifest-homol-gru"
  manifest_prod_gru_name     = "delivery-service-manifest-prod-gru"
  deploy_pipeline_homol_name = "deploy-delivery-service-homol"
  deploy_pipeline_prod_name  = "deploy-delivery-service-prod"
}
