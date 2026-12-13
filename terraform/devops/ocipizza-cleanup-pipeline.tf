#
# devops/ocipizza-cleanup-pipeline.tf
#

module "ocipizza_cleanup_pipeline" {
  source = "./ocipizza-cleanup-pipeline"

  project_id        = oci_devops_project.ocipizza.id
  repository_id     = oci_devops_repository.ocipizza.id
  repository_url    = oci_devops_repository.ocipizza.http_url
  repository_branch = local.github_repository_branch
  private_subnet_id = var.private_subnet_id

  cleanup_targets = {
    for target, config in var.kubernetes_ingress_targets : target => {
      cluster_id    = config.cluster_id
      oci_auth_mode = config.oci_auth_mode
    }
  }

  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}
