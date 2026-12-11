#
# devops/build-pipelines.tf
#

# Pipeline responsável por executar os bootstraps dos serviços.
module "bootstrap_build_pipeline" {
  source = "./bootstrap"

  compartment_id    = var.compartment_id
  project_id        = oci_devops_project.ocipizza.id
  repository_id     = oci_devops_repository.ocipizza.id
  repository_url    = oci_devops_repository.ocipizza.http_url
  repository_branch = local.github_repository_branch
  private_subnet_id = var.private_subnet_id

  mysql_primary_region                        = var.mysql_primary_region
  mysql_secondary_region                      = var.mysql_secondary_region
  mysql_primary_host                          = var.mysql_primary_host
  mysql_primary_db_system_id                  = var.mysql_primary_db_system_id
  mysql_secondary_db_system_id                = var.mysql_secondary_db_system_id
  mysql_admin_credentials_secret_id           = var.mysql_admin_credentials_secret_id
  mysql_replication_credentials_secret_id     = var.mysql_replication_credentials_secret_id
  user_service_database_credentials_secret_id = var.user_service_database_credentials_secret_id
}

# Pipeline independente responsável pelos Ingress Controllers da plataforma.
module "kubernetes_build_pipeline" {
  source = "./kubernetes"

  project_id        = oci_devops_project.ocipizza.id
  repository_id     = oci_devops_repository.ocipizza.id
  repository_url    = oci_devops_repository.ocipizza.http_url
  repository_branch = local.github_repository_branch
  private_subnet_id = var.private_subnet_id

  ingress_targets = var.ingress_targets

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Pipeline independente para remoção controlada dos recursos Kubernetes.
module "kubernetes_cleanup_build_pipeline" {
  source = "./kubernetes-cleanup"

  project_id        = oci_devops_project.ocipizza.id
  repository_id     = oci_devops_repository.ocipizza.id
  repository_url    = oci_devops_repository.ocipizza.http_url
  repository_branch = local.github_repository_branch
  private_subnet_id = var.private_subnet_id

  ingress_targets = var.ingress_targets

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Pipeline responsável por validar, testar e construir o pizza-service.
module "pizza_service_pipeline" {
  source = "./pizza-service"

  project_id               = oci_devops_project.ocipizza.id
  repository_id            = oci_devops_repository.ocipizza.id
  repository_url           = oci_devops_repository.ocipizza.http_url
  repository_branch        = local.github_repository_branch
  private_subnet_id        = var.private_subnet_id
  container_repository_url = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/pizza-service"
  manifest_repository_id   = var.manifest_repository_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Pipeline responsável por validar, testar e construir o user-service.
module "user_service_pipeline" {
  source = "./user-service"

  project_id               = oci_devops_project.ocipizza.id
  repository_id            = oci_devops_repository.ocipizza.id
  repository_url           = oci_devops_repository.ocipizza.http_url
  repository_branch        = local.github_repository_branch
  private_subnet_id        = var.private_subnet_id
  container_repository_url = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/user-service"
  manifest_repository_id   = var.manifest_repository_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Pipeline responsável por validar, testar e construir o notification-service.
module "notification_service_pipeline" {
  source = "./notification-service"

  project_id               = oci_devops_project.ocipizza.id
  repository_id            = oci_devops_repository.ocipizza.id
  repository_url           = oci_devops_repository.ocipizza.http_url
  repository_branch        = local.github_repository_branch
  private_subnet_id        = var.private_subnet_id
  container_repository_url = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/notification-service"
  manifest_repository_id   = var.manifest_repository_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Pipeline responsável por validar, testar e construir o frontend-service.
module "frontend_service_pipeline" {
  source = "./frontend-service"

  project_id               = oci_devops_project.ocipizza.id
  repository_id            = oci_devops_repository.ocipizza.id
  repository_url           = oci_devops_repository.ocipizza.http_url
  repository_branch        = local.github_repository_branch
  private_subnet_id        = var.private_subnet_id
  container_repository_url = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/frontend-service"
  manifest_repository_id   = var.manifest_repository_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Pipeline responsável por validar, testar e construir o delivery-service.
module "delivery_service_pipeline" {
  source = "./delivery-service"

  project_id               = oci_devops_project.ocipizza.id
  repository_id            = oci_devops_repository.ocipizza.id
  repository_url           = oci_devops_repository.ocipizza.http_url
  repository_branch        = local.github_repository_branch
  private_subnet_id        = var.private_subnet_id
  container_repository_url = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/delivery-service"
  manifest_repository_id   = var.manifest_repository_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Pipeline responsável por validar, testar e construir o chatbot-service.
module "chatbot_service_pipeline" {
  source = "./chatbot-service"

  project_id               = oci_devops_project.ocipizza.id
  repository_id            = oci_devops_repository.ocipizza.id
  repository_url           = oci_devops_repository.ocipizza.http_url
  repository_branch        = local.github_repository_branch
  private_subnet_id        = var.private_subnet_id
  container_repository_url = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/chatbot-service"
  manifest_repository_id   = var.manifest_repository_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Pipeline responsável por validar, testar e construir o admin-service.
module "admin_service_pipeline" {
  source = "./admin-service"

  project_id               = oci_devops_project.ocipizza.id
  repository_id            = oci_devops_repository.ocipizza.id
  repository_url           = oci_devops_repository.ocipizza.http_url
  repository_branch        = local.github_repository_branch
  private_subnet_id        = var.private_subnet_id
  container_repository_url = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/admin-service"
  manifest_repository_id   = var.manifest_repository_id
  admin_service_log_id_gru = var.admin_service_log_id_gru
  admin_service_log_id_vcp = var.admin_service_log_id_vcp

  oke_gru_deploy_environment_id = module.deploy_environments.oke_gru_id

  # oke_vcp_deploy_environment_id = module.deploy_environments.oke_vcp_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}
