#
# devops/delivery-service/trigger-deployment.tf
#

/* Homologação temporariamente desabilitada por limite de recursos.
resource "oci_devops_build_pipeline_stage" "trigger_homol_deployment" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "TRIGGER_DEPLOYMENT_PIPELINE"
  display_name              = "trigger-delivery-service-homol-deployment"
  description               = "Dispara o Deployment Pipeline de homologação do delivery-service."

  build_pipeline_stage_predecessor_collection {
    items { id = oci_devops_build_pipeline_stage.deliver_manifests.id }
  }

  deploy_pipeline_id             = oci_devops_deploy_pipeline.delivery_service_homol.id
  is_pass_all_parameters_enabled = true
}
*/

resource "oci_devops_build_pipeline_stage" "trigger_prod_deployment" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "TRIGGER_DEPLOYMENT_PIPELINE"
  display_name              = "trigger-delivery-service-prod-deployment"
  description               = "Dispara o Deployment Pipeline de produção do delivery-service."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.deliver_manifests.id
    }
  }

  deploy_pipeline_id             = oci_devops_deploy_pipeline.delivery_service_prod.id
  is_pass_all_parameters_enabled = true
}
