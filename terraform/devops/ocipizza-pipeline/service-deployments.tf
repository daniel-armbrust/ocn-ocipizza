#
# devops/ocipizza-pipeline/service-deployments.tf
#

# Integra a imagem e os manifestos do admin-service ao pipeline completo da aplicação.
module "admin_service_deployment" {
  source = "./admin-service"

  build_pipeline_id                  = oci_devops_build_pipeline.this.id
  deploy_pipeline_id                 = oci_devops_deploy_pipeline.ocipizza.id
  oke_gru_deploy_environment_id      = var.oke_gru_deploy_environment_id
  repository_id                      = var.repository_id
  repository_url                     = var.repository_url
  repository_branch                  = var.repository_branch
  private_subnet_id                  = var.private_subnet_id
  build_runner_image                 = var.build_runner_image
  build_runner_ocpus                 = var.build_runner_ocpus
  build_runner_memory_in_gbs         = var.build_runner_memory_in_gbs
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  image_artifact_id                  = var.admin_service_image_artifact_id
  manifest_artifact_ids              = var.admin_service_manifest_artifact_ids
  service_name                       = "admin-service"
}

# Integra a imagem e os manifestos do frontend-service ao pipeline completo da aplicação.
module "frontend_service_deployment" {
  source = "./frontend-service"

  build_pipeline_id                  = oci_devops_build_pipeline.this.id
  deploy_pipeline_id                 = oci_devops_deploy_pipeline.ocipizza.id
  oke_gru_deploy_environment_id      = var.oke_gru_deploy_environment_id
  repository_id                      = var.repository_id
  repository_url                     = var.repository_url
  repository_branch                  = var.repository_branch
  private_subnet_id                  = var.private_subnet_id
  build_runner_image                 = var.build_runner_image
  build_runner_ocpus                 = var.build_runner_ocpus
  build_runner_memory_in_gbs         = var.build_runner_memory_in_gbs
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  image_artifact_id                  = var.frontend_service_image_artifact_id
  manifest_artifact_ids              = var.frontend_service_manifest_artifact_ids
  service_name                       = "frontend-service"
}

# Integra a imagem e os manifestos do delivery-service ao pipeline completo da aplicação.
module "delivery_service_deployment" {
  source = "./delivery-service"

  build_pipeline_id                  = oci_devops_build_pipeline.this.id
  deploy_pipeline_id                 = oci_devops_deploy_pipeline.ocipizza.id
  oke_gru_deploy_environment_id      = var.oke_gru_deploy_environment_id
  repository_id                      = var.repository_id
  repository_url                     = var.repository_url
  repository_branch                  = var.repository_branch
  private_subnet_id                  = var.private_subnet_id
  build_runner_image                 = var.build_runner_image
  build_runner_ocpus                 = var.build_runner_ocpus
  build_runner_memory_in_gbs         = var.build_runner_memory_in_gbs
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  image_artifact_id                  = var.delivery_service_image_artifact_id
  manifest_artifact_ids              = var.delivery_service_manifest_artifact_ids
  service_name                       = "delivery-service"
}

# Integra a imagem e os manifestos do notification-service ao pipeline completo da aplicação.
module "notification_service_deployment" {
  source = "./notification-service"

  build_pipeline_id                  = oci_devops_build_pipeline.this.id
  deploy_pipeline_id                 = oci_devops_deploy_pipeline.ocipizza.id
  oke_gru_deploy_environment_id      = var.oke_gru_deploy_environment_id
  repository_id                      = var.repository_id
  repository_url                     = var.repository_url
  repository_branch                  = var.repository_branch
  private_subnet_id                  = var.private_subnet_id
  build_runner_image                 = var.build_runner_image
  build_runner_ocpus                 = var.build_runner_ocpus
  build_runner_memory_in_gbs         = var.build_runner_memory_in_gbs
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  image_artifact_id                  = var.notification_service_image_artifact_id
  manifest_artifact_ids              = var.notification_service_manifest_artifact_ids
  service_name                       = "notification-service"
}

# Integra a imagem e os manifestos do order-service ao pipeline completo da aplicação.
module "order_service_deployment" {
  source = "./order-service"

  build_pipeline_id                  = oci_devops_build_pipeline.this.id
  deploy_pipeline_id                 = oci_devops_deploy_pipeline.ocipizza.id
  oke_gru_deploy_environment_id      = var.oke_gru_deploy_environment_id
  repository_id                      = var.repository_id
  repository_url                     = var.repository_url
  repository_branch                  = var.repository_branch
  private_subnet_id                  = var.private_subnet_id
  build_runner_image                 = var.build_runner_image
  build_runner_ocpus                 = var.build_runner_ocpus
  build_runner_memory_in_gbs         = var.build_runner_memory_in_gbs
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  image_artifact_id                  = var.order_service_image_artifact_id
  manifest_artifact_ids              = var.order_service_manifest_artifact_ids
  service_name                       = "order-service"
}

# Integra a imagem e os manifestos do pizza-service ao pipeline completo da aplicação.
module "pizza_service_deployment" {
  source = "./pizza-service"

  build_pipeline_id                  = oci_devops_build_pipeline.this.id
  deploy_pipeline_id                 = oci_devops_deploy_pipeline.ocipizza.id
  oke_gru_deploy_environment_id      = var.oke_gru_deploy_environment_id
  repository_id                      = var.repository_id
  repository_url                     = var.repository_url
  repository_branch                  = var.repository_branch
  private_subnet_id                  = var.private_subnet_id
  build_runner_image                 = var.build_runner_image
  build_runner_ocpus                 = var.build_runner_ocpus
  build_runner_memory_in_gbs         = var.build_runner_memory_in_gbs
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  image_artifact_id                  = var.pizza_service_image_artifact_id
  manifest_artifact_ids              = var.pizza_service_manifest_artifact_ids
  service_name                       = "pizza-service"
}

# Integra a imagem e os manifestos do user-service ao pipeline completo da aplicação.
module "user_service_deployment" {
  source = "./user-service"

  build_pipeline_id                  = oci_devops_build_pipeline.this.id
  deploy_pipeline_id                 = oci_devops_deploy_pipeline.ocipizza.id
  oke_gru_deploy_environment_id      = var.oke_gru_deploy_environment_id
  repository_id                      = var.repository_id
  repository_url                     = var.repository_url
  repository_branch                  = var.repository_branch
  private_subnet_id                  = var.private_subnet_id
  build_runner_image                 = var.build_runner_image
  build_runner_ocpus                 = var.build_runner_ocpus
  build_runner_memory_in_gbs         = var.build_runner_memory_in_gbs
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  image_artifact_id                  = var.user_service_image_artifact_id
  manifest_artifact_ids              = var.user_service_manifest_artifact_ids
  service_name                       = "user-service"
}
