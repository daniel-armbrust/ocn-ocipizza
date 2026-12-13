#
# devops/build-pipelines.tf
#

module "admin_service_build_pipeline" {
  source = "./build-pipelines/admin-service"

  project_id                         = oci_devops_project.ocipizza.id
  repository_id                      = oci_devops_repository.ocipizza.id
  repository_url                     = oci_devops_repository.ocipizza.http_url
  repository_branch                  = local.github_repository_branch
  private_subnet_id                  = var.private_subnet_id
  container_repository_url           = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/admin-service"
  manifest_repository_id             = var.manifest_repository_id
  oci_auth_mode                      = var.oci_auth_mode
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}

module "frontend_service_build_pipeline" {
  source = "./build-pipelines/frontend-service"

  project_id                         = oci_devops_project.ocipizza.id
  repository_id                      = oci_devops_repository.ocipizza.id
  repository_url                     = oci_devops_repository.ocipizza.http_url
  repository_branch                  = local.github_repository_branch
  private_subnet_id                  = var.private_subnet_id
  container_repository_url           = var.frontend_service_container_repository_url
  manifest_repository_id             = var.manifest_repository_id
  oci_auth_mode                      = var.oci_auth_mode
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}
