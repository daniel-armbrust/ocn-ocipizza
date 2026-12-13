#
# devops/ocipizza-pipeline/kubernetes.tf
#

# Stages responsáveis pela preparação compartilhada dos clusters OKE.
module "kubernetes" {
  source = "./kubernetes"

  project_id                         = var.project_id
  build_pipeline_id                  = oci_devops_build_pipeline.this.id
  repository_id                      = var.repository_id
  repository_url                     = var.repository_url
  repository_branch                  = var.repository_branch
  private_subnet_id                  = var.private_subnet_id
  build_runner_image                 = var.build_runner_image
  build_runner_ocpus                 = var.build_runner_ocpus
  build_runner_memory_in_gbs         = var.build_runner_memory_in_gbs
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  manifest_repository_id             = var.manifest_repository_id
}
