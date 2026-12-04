#
# devops/chatbot-service/locals.tf
#

locals {
  build_pipeline_name     = "chatbot-service"
  build_source_name       = "ocipizza-source"
  build_spec_file         = "services/chatbot-service/build_spec.yaml"
  output_artifact_name    = "chatbot-service-image"
  manifest_homol_gru_name = "chatbot-service-manifest-homol-gru"
  manifest_homol_vcp_name = "chatbot-service-manifest-homol-vcp"
  manifest_prod_gru_name  = "chatbot-service-manifest-prod-gru"
  manifest_prod_vcp_name  = "chatbot-service-manifest-prod-vcp"
}
