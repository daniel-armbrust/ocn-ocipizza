#
# devops/chatbot-service/locals.tf
#

locals {
  build_source_name          = "ocipizza-source"
  build_spec_file            = "services/chatbot-service/build_spec.yaml"
  output_artifact_name       = "chatbot-service-image"
  manifest_homol_gru_name    = "chatbot-service-manifest-homol-gru"
  manifest_prod_gru_name     = "chatbot-service-manifest-prod-gru"
  deploy_pipeline_homol_name = "deploy-chatbot-service-homol"
  deploy_pipeline_prod_name  = "deploy-chatbot-service-prod"
}
