#
# devops/ocipizza-pipeline.tf
#

module "ocipizza_pipeline" {
  source = "./ocipizza-pipeline"

  project_id                             = oci_devops_project.ocipizza.id
  oke_gru_deploy_environment_id          = oci_devops_deploy_environment.oke_gru.id
  admin_service_log_id_gru               = var.admin_service_log_id_gru
  repository_id                          = oci_devops_repository.ocipizza.id
  repository_url                         = oci_devops_repository.ocipizza.http_url
  repository_branch                      = local.github_repository_branch
  private_subnet_id                      = var.private_subnet_id
  admin_service_image_artifact_id        = module.admin_service_build_pipeline.image_artifact_id
  admin_service_manifest_artifact_ids    = module.admin_service_build_pipeline.manifest_artifact_ids
  frontend_service_log_id_gru            = var.frontend_service_log_id_gru
  frontend_service_image_artifact_id     = module.frontend_service_build_pipeline.image_artifact_id
  frontend_service_manifest_artifact_ids = module.frontend_service_build_pipeline.manifest_artifact_ids
  vault_id                               = var.vault_id
  redis_host                             = var.redis_host
  oci_auth_mode                          = var.oci_auth_mode
  manifest_repository_id                 = var.manifest_repository_id
  ingress_targets                        = var.kubernetes_ingress_targets
  stage_execution_timeout_in_seconds     = var.stage_execution_timeout_in_seconds
}
