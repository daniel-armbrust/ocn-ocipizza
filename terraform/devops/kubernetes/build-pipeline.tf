#
# terraform/devops/kubernetes/build-pipeline.tf
#

resource "oci_devops_build_pipeline" "kubernetes" {
  project_id   = var.project_id
  display_name = "kubernetes"
  description  = "Pipeline dos componentes Kubernetes da aplicação OCI Pizza."

  build_pipeline_parameters {
    dynamic "items" {
      for_each = local.build_pipeline_parameters

      content {
        name          = items.value.name
        default_value = items.value.default_value
        description   = items.value.description
      }
    }
  }
}

module "namespaces" {
  source = "./namespaces"

  build_pipeline_id                  = oci_devops_build_pipeline.kubernetes.id
  repository_id                      = var.repository_id
  repository_url                     = var.repository_url
  repository_branch                  = var.repository_branch
  private_subnet_id                  = var.private_subnet_id
  build_runner_image                 = var.build_runner_image
  build_runner_ocpus                 = var.build_runner_ocpus
  build_runner_memory_in_gbs         = var.build_runner_memory_in_gbs
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}

module "ingress_controllers" {
  source = "./ingress-controllers"

  build_pipeline_id                  = oci_devops_build_pipeline.kubernetes.id
  namespace_stage_ids                = module.namespaces.stage_ids
  repository_id                      = var.repository_id
  repository_url                     = var.repository_url
  repository_branch                  = var.repository_branch
  private_subnet_id                  = var.private_subnet_id
  build_runner_image                 = var.build_runner_image
  build_runner_ocpus                 = var.build_runner_ocpus
  build_runner_memory_in_gbs         = var.build_runner_memory_in_gbs
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}
