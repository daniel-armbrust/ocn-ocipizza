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
  deploy_pipeline_id                 = oci_devops_deploy_pipeline.ocipizza.id
  oke_gru_deploy_environment_id      = var.oke_gru_deploy_environment_id
  certificate_stage_id               = module.fn_certificate_renewer.certificate_stage_id

  /* Stages de homologação desabilitados temporariamente por limite de recursos.
  service_homol_stage_ids = {
    admin        = module.admin_service_deployment.homol_stage_id
    frontend     = module.frontend_service_deployment.homol_stage_id
    delivery     = module.delivery_service_deployment.homol_stage_id
    notification = module.notification_service_deployment.homol_stage_id
    order        = module.order_service_deployment.homol_stage_id
    pizza        = module.pizza_service_deployment.homol_stage_id
    user         = module.user_service_deployment.homol_stage_id
  }
  */

  service_prod_stage_ids = {
    admin        = module.admin_service_deployment.prod_stage_id
    frontend     = module.frontend_service_deployment.prod_stage_id
    delivery     = module.delivery_service_deployment.prod_stage_id
    notification = module.notification_service_deployment.prod_stage_id
    order        = module.order_service_deployment.prod_stage_id
    pizza        = module.pizza_service_deployment.prod_stage_id
    user         = module.user_service_deployment.prod_stage_id
  }
}
