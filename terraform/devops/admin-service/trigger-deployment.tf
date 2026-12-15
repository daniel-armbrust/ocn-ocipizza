#
# devops/admin-service/trigger-deployment.tf
#

# Homologação é disparada automaticamente depois da publicação dos artefatos.
resource "oci_devops_build_pipeline_stage" "trigger_homol_deployment" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "TRIGGER_DEPLOYMENT_PIPELINE"
  display_name              = "trigger-admin-service-homol-deployment"
  description               = "Dispara o Deployment Pipeline de homologação do admin-service."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.deliver_manifests.id
    }
  }

  deploy_pipeline_id             = oci_devops_deploy_pipeline.admin_service_homol.id
  is_pass_all_parameters_enabled = true
}

# Produção é disparada e aguarda aprovação no Deployment Pipeline de destino.
resource "oci_devops_build_pipeline_stage" "trigger_prod_deployment" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "TRIGGER_DEPLOYMENT_PIPELINE"
  display_name              = "trigger-admin-service-prod-deployment"
  description               = "Dispara o Deployment Pipeline de produção do admin-service."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.deliver_manifests.id
    }
  }

  deploy_pipeline_id             = oci_devops_deploy_pipeline.admin_service_prod.id
  is_pass_all_parameters_enabled = true
}
