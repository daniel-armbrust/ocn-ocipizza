#
# devops/notification-service/trigger-deployment.tf
#

/* Homologação temporariamente desabilitada por limite de recursos.
resource "oci_devops_build_pipeline_stage" "trigger_homol" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "TRIGGER_DEPLOYMENT_PIPELINE"
  display_name              = "trigger-notification-service-homol-deployment"
  description               = "Dispara o Deployment Pipeline de homologação do notification-service."

  build_pipeline_stage_predecessor_collection {
    items { id = oci_devops_build_pipeline_stage.deliver_manifests.id }
  }

  deploy_pipeline_id             = oci_devops_deploy_pipeline.homol.id
  is_pass_all_parameters_enabled = true
}
*/

# Produção é disparada e aguarda aprovação no Deployment Pipeline de destino.
resource "oci_devops_build_pipeline_stage" "trigger_prod" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "TRIGGER_DEPLOYMENT_PIPELINE"
  display_name              = "trigger-notification-service-prod-deployment"
  description               = "Dispara o Deployment Pipeline de produção do notification-service."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.deliver_manifests.id
    }
  }

  deploy_pipeline_id             = oci_devops_deploy_pipeline.prod.id
  is_pass_all_parameters_enabled = true
}
