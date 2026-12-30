#
# devops/pipelines.tf
#
# Instancia os pipelines independentes dos microsserviços OCI Pizza.
#

# Cria o Build e os Deployment Pipelines independentes do admin-service.
module "admin_service_pipeline" {
  source = "./admin-service"

  project_id                         = oci_devops_project.ocipizza.id
  repository_id                      = oci_devops_repository.ocipizza.id
  repository_url                     = oci_devops_repository.ocipizza.http_url
  repository_branch                  = local.github_repository_branch
  private_subnet_id                  = var.private_subnet_id
  container_repository_url           = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/admin-service"
  manifest_repository_id             = var.manifest_repository_id
  oci_auth_mode                      = var.oci_auth_mode
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  oke_gru_deploy_environment_id      = oci_devops_deploy_environment.oke_gru.id
  admin_service_log_id_gru           = var.admin_service_log_id_gru
  objectstorage_namespace            = var.objectstorage_namespace
}

# Cria o Build e os Deployment Pipelines independentes do frontend-service.
module "frontend_service_pipeline" {
  source = "./frontend-service"

  project_id                         = oci_devops_project.ocipizza.id
  repository_id                      = oci_devops_repository.ocipizza.id
  repository_url                     = oci_devops_repository.ocipizza.http_url
  repository_branch                  = local.github_repository_branch
  private_subnet_id                  = var.private_subnet_id
  container_repository_url           = var.frontend_service_container_repository_url
  manifest_repository_id             = var.manifest_repository_id
  oci_auth_mode                      = var.oci_auth_mode
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  oke_gru_deploy_environment_id      = oci_devops_deploy_environment.oke_gru.id
  frontend_service_log_id_gru        = var.frontend_service_log_id_gru
}

# Cria o Build e os Deployment Pipelines independentes do delivery-service.
module "delivery_service_pipeline" {
  source = "./delivery-service"

  project_id                         = oci_devops_project.ocipizza.id
  compartment_id                     = var.compartment_id
  repository_id                      = oci_devops_repository.ocipizza.id
  repository_url                     = oci_devops_repository.ocipizza.http_url
  repository_branch                  = local.github_repository_branch
  private_subnet_id                  = var.private_subnet_id
  container_repository_url           = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/delivery-service"
  manifest_repository_id             = var.manifest_repository_id
  oci_auth_mode                      = var.oci_auth_mode
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  oke_gru_deploy_environment_id      = oci_devops_deploy_environment.oke_gru.id
  delivery_service_log_id_gru        = var.delivery_service_log_id_gru
}

# Cria o Build e os Deployment Pipelines independentes do chatbot-service.
module "chatbot_service_pipeline" {
  source = "./chatbot-service"

  project_id                         = oci_devops_project.ocipizza.id
  repository_id                      = oci_devops_repository.ocipizza.id
  repository_url                     = oci_devops_repository.ocipizza.http_url
  repository_branch                  = local.github_repository_branch
  private_subnet_id                  = var.private_subnet_id
  container_repository_url           = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/chatbot-service"
  manifest_repository_id             = var.manifest_repository_id
  oci_auth_mode                      = var.oci_auth_mode
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  oke_gru_deploy_environment_id      = oci_devops_deploy_environment.oke_gru.id
  chatbot_service_log_id_gru         = var.chatbot_service_log_id_gru
}

# Cria o Build e os Deployment Pipelines independentes do notification-service.
module "notification_service_pipeline" {
  source = "./notification-service"

  project_id                         = oci_devops_project.ocipizza.id
  compartment_id                     = var.compartment_id
  notification_queue_id_gru          = var.notification_queue_id_gru
  repository_id                      = oci_devops_repository.ocipizza.id
  repository_url                     = oci_devops_repository.ocipizza.http_url
  repository_branch                  = local.github_repository_branch
  private_subnet_id                  = var.private_subnet_id
  container_repository_url           = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/notification-service"
  manifest_repository_id             = var.manifest_repository_id
  oci_auth_mode                      = var.oci_auth_mode
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  oke_gru_deploy_environment_id      = oci_devops_deploy_environment.oke_gru.id
  notification_service_log_id_gru    = var.notification_service_log_id_gru
}

# Cria o Build e os Deployment Pipelines independentes do order-service.
module "order_service_pipeline" {
  source = "./order-service"

  project_id                         = oci_devops_project.ocipizza.id
  compartment_id                     = var.compartment_id
  notification_queue_id_gru          = var.notification_queue_id_gru
  repository_id                      = oci_devops_repository.ocipizza.id
  repository_url                     = oci_devops_repository.ocipizza.http_url
  repository_branch                  = local.github_repository_branch
  private_subnet_id                  = var.private_subnet_id
  container_repository_url           = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/order-service"
  manifest_repository_id             = var.manifest_repository_id
  oci_auth_mode                      = var.oci_auth_mode
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  oke_gru_deploy_environment_id      = oci_devops_deploy_environment.oke_gru.id
  order_service_log_id_gru           = var.order_service_log_id_gru
}

# Cria o Build e os Deployment Pipelines independentes do pizza-service.
module "pizza_service_pipeline" {
  source = "./pizza-service"

  project_id                         = oci_devops_project.ocipizza.id
  compartment_id                     = var.compartment_id
  repository_id                      = oci_devops_repository.ocipizza.id
  repository_url                     = oci_devops_repository.ocipizza.http_url
  repository_branch                  = local.github_repository_branch
  private_subnet_id                  = var.private_subnet_id
  container_repository_url           = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/pizza-service"
  manifest_repository_id             = var.manifest_repository_id
  oci_auth_mode                      = var.oci_auth_mode
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
  oke_gru_deploy_environment_id      = oci_devops_deploy_environment.oke_gru.id
  pizza_service_log_id_gru           = var.pizza_service_log_id_gru
}

# Cria o Build e os Deployment Pipelines independentes do user-service.
module "user_service_pipeline" {
  source = "./user-service"

  project_id                                 = oci_devops_project.ocipizza.id
  notification_queue_id_gru                  = var.notification_queue_id_gru
  repository_id                              = oci_devops_repository.ocipizza.id
  repository_url                             = oci_devops_repository.ocipizza.http_url
  repository_branch                          = local.github_repository_branch
  private_subnet_id                          = var.private_subnet_id
  container_repository_url                   = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/user-service"
  manifest_repository_id                     = var.manifest_repository_id
  oci_auth_mode                              = var.oci_auth_mode
  stage_execution_timeout_in_seconds         = var.stage_execution_timeout_in_seconds
  oke_gru_deploy_environment_id              = oci_devops_deploy_environment.oke_gru.id
  user_service_log_id_gru                    = var.user_service_log_id_gru
  user_service_jwt_private_key_secret_id_gru = var.user_service_jwt_private_key_secret_id_gru
}

# Cria o Build Pipeline que constrói e publica a imagem da Function
# fn-certificate-renewer no OCIR.
module "fn_certificate_renewer_pipeline" {
  source = "./fn-certificate-renewer"

  compartment_id                     = var.compartment_id
  project_id                         = oci_devops_project.ocipizza.id
  repository_id                      = oci_devops_repository.ocipizza.id
  repository_url                     = oci_devops_repository.ocipizza.http_url
  repository_branch                  = local.github_repository_branch
  private_subnet_id                  = var.private_subnet_id
  container_repository_url           = "gru.ocir.io/${var.objectstorage_namespace}/ocipizza/fn-certificate-renewer"
  production_application_id          = var.certificate_renewer_production_application_id
  staging_application_id             = var.certificate_renewer_staging_application_id
  function_region                    = var.certificate_renewer_region
  oci_auth_mode                      = var.devops_oci_auth_mode
  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}

# Cria o pipeline completo da aplicação, incluindo bootstrap, Kubernetes e serviços.
module "ocipizza_pipeline" {
  source = "./ocipizza-pipeline"

  # Projeto DevOps e compartment onde o pipeline será criado.
  project_id                = oci_devops_project.ocipizza.id
  compartment_id            = var.compartment_id
  notification_queue_id_gru = var.notification_queue_id_gru
  objectstorage_namespace   = var.objectstorage_namespace

  # Sistemas MySQL e secrets usados pelos stages de bootstrap.
  mysql_primary_db_system_id              = var.mysql_primary_db_system_id
  mysql_secondary_db_system_id            = var.mysql_secondary_db_system_id
  mysql_primary_host                      = var.mysql_primary_host
  mysql_admin_credentials_secret_id       = var.mysql_admin_credentials_secret_id
  mysql_replication_credentials_secret_id = var.mysql_replication_credentials_secret_id

  # Ambiente de deployment que aponta para o cluster OKE de GRU.
  oke_gru_deploy_environment_id = oci_devops_deploy_environment.oke_gru.id

  # Repositório de código usado pelo Managed Build.
  repository_id  = oci_devops_repository.ocipizza.id
  repository_url = oci_devops_repository.ocipizza.http_url

  repository_branch = local.github_repository_branch

  # Sub-rede privada usada pelos runners do OCI DevOps.
  private_subnet_id = var.private_subnet_id

  # Artefatos e logs do admin-service.
  admin_service_log_id_gru            = var.admin_service_log_id_gru
  admin_service_image_artifact_id     = module.admin_service_pipeline.image_artifact_id
  admin_service_manifest_artifact_ids = module.admin_service_pipeline.manifest_artifact_ids

  # Artefatos e logs do frontend-service.
  frontend_service_log_id_gru            = var.frontend_service_log_id_gru
  frontend_service_image_artifact_id     = module.frontend_service_pipeline.image_artifact_id
  frontend_service_manifest_artifact_ids = module.frontend_service_pipeline.manifest_artifact_ids

  # Artefatos e logs do delivery-service.
  delivery_service_log_id_gru            = var.delivery_service_log_id_gru
  delivery_service_image_artifact_id     = module.delivery_service_pipeline.image_artifact_id
  delivery_service_manifest_artifact_ids = module.delivery_service_pipeline.manifest_artifact_ids

  # Artefatos e logs do notification-service.
  notification_service_log_id_gru            = var.notification_service_log_id_gru
  notification_service_image_artifact_id     = module.notification_service_pipeline.image_artifact_id
  notification_service_manifest_artifact_ids = module.notification_service_pipeline.manifest_artifact_ids

  # Artefatos e logs do order-service.
  order_service_log_id_gru            = var.order_service_log_id_gru
  order_service_image_artifact_id     = module.order_service_pipeline.image_artifact_id
  order_service_manifest_artifact_ids = module.order_service_pipeline.manifest_artifact_ids

  # Artefatos e logs do pizza-service.
  pizza_service_log_id_gru            = var.pizza_service_log_id_gru
  pizza_service_image_artifact_id     = module.pizza_service_pipeline.image_artifact_id
  pizza_service_manifest_artifact_ids = module.pizza_service_pipeline.manifest_artifact_ids

  # Artefatos, logs e credenciais de banco do user-service.
  user_service_log_id_gru                     = var.user_service_log_id_gru
  user_service_image_artifact_id              = module.user_service_pipeline.image_artifact_id
  user_service_manifest_artifact_ids          = module.user_service_pipeline.manifest_artifact_ids
  user_service_database_credentials_secret_id = var.user_service_database_credentials_secret_id
  user_service_jwt_private_key_secret_id_gru  = var.user_service_jwt_private_key_secret_id_gru

  # Vault usado na configuração dos secrets Kubernetes.
  vault_id = var.vault_id

  # Configurações de autenticação e armazenamento dos manifestos.
  oci_auth_mode          = var.oci_auth_mode
  devops_oci_auth_mode   = var.devops_oci_auth_mode
  manifest_repository_id = var.manifest_repository_id

  # Clusters e parâmetros dos ambientes atendidos pelo Ingress.
  ingress_targets = var.kubernetes_ingress_targets

  # Tempo máximo permitido para cada stage de build.
  stage_execution_timeout_in_seconds    = var.stage_execution_timeout_in_seconds
  certificate_renewer_region            = var.certificate_renewer_region
  certificate_renewer_build_pipeline_id = module.fn_certificate_renewer_pipeline.build_pipeline_id
}

# Cria o pipeline de limpeza dos recursos Kubernetes da aplicação.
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

  # O cleanup completo deve terminar em no máximo 15 minutos, em conjunto
  # com o timeout definido no Build Spec do pipeline.
  stage_execution_timeout_in_seconds = 900
}
