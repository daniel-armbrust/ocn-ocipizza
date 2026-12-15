#
# devops/order-service/locals.tf
#

locals {
  build_source_name          = "ocipizza-source"
  build_spec_file            = "services/order-service/build_spec.yaml"
  output_artifact_name       = "order-service-image"
  manifest_homol_gru_name    = "order-service-manifest-homol-gru"
  manifest_prod_gru_name     = "order-service-manifest-prod-gru"
  deploy_pipeline_homol_name = "deploy-order-service-homol"
  deploy_pipeline_prod_name  = "deploy-order-service-prod"
}
