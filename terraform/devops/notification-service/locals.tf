#
# devops/notification-service/locals.tf
#

locals {
  build_source_name          = "ocipizza-source"
  build_spec_file            = "services/notification-service/build_spec.yaml"
  output_artifact_name       = "notification-service-image"
  manifest_homol_gru_name    = "notification-service-manifest-homol-gru"
  manifest_prod_gru_name     = "notification-service-manifest-prod-gru"
  deploy_pipeline_homol_name = "deploy-notification-service-homol"
  deploy_pipeline_prod_name  = "deploy-notification-service-prod"
}
