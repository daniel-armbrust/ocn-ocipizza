#
# devops/deployment-pipelines.tf
#

module "admin_service_deployment_pipeline" {
  source = "./deployment-pipelines/admin-service"

  project_id                    = oci_devops_project.ocipizza.id
  oke_gru_deploy_environment_id = oci_devops_deploy_environment.oke_gru.id
  admin_service_log_id_gru      = var.admin_service_log_id_gru
  manifest_artifact_ids         = module.admin_service_build_pipeline.manifest_artifact_ids
}

module "frontend_service_deployment_pipeline" {
  source = "./deployment-pipelines/frontend-service"

  project_id                    = oci_devops_project.ocipizza.id
  oke_gru_deploy_environment_id = oci_devops_deploy_environment.oke_gru.id
  frontend_service_log_id_gru   = var.frontend_service_log_id_gru
  manifest_artifact_ids         = module.frontend_service_build_pipeline.manifest_artifact_ids
}
