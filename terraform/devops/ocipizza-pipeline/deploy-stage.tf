# devops/ocipizza-pipeline/deploy-stage.tf
#

# Dispara o único Deployment Pipeline do fluxo completo depois que os dois
# serviços tiverem publicado seus artefatos.
resource "oci_devops_build_pipeline_stage" "deploy_ocipizza" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "TRIGGER_DEPLOYMENT_PIPELINE"
  display_name              = "deploy-ocipizza"
  description               = "Dispara o deployment completo da aplicação OCI Pizza."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.admin_service_deliver.id
    }

    items {
      id = oci_devops_build_pipeline_stage.frontend_service_deliver.id
    }

    items {
      id = module.kubernetes.ingress_manifest_delivery_stage_ids["homol"]
    }

    items {
      id = module.kubernetes.ingress_manifest_delivery_stage_ids["prod"]
    }
  }

  deploy_pipeline_id             = oci_devops_deploy_pipeline.ocipizza.id
  is_pass_all_parameters_enabled = true
}
