#
# devops/bootstrap/build-pipeline.tf
#

# Orquestra os bootstraps dos serviços da aplicação. Cada serviço deve possuir
# seu próprio Managed Build stage para manter configuração, logs e falhas
# isolados. O MySQL prepara a replicação, enquanto pizza-service e
# delivery-service inicializam seus próprios conjuntos de dados.
resource "oci_devops_build_pipeline" "bootstrap_ocipizza" {
  project_id   = var.project_id
  display_name = local.build_pipeline_name
  description  = "Pipeline de inicialização dos dados dos serviços da aplicação OCI Pizza."

  build_pipeline_parameters {
    items {
      name          = "NOSQL_COMPARTMENT_ID"
      default_value = var.compartment_id
      description   = "OCID do compartment que contém as tabelas OCI NoSQL da aplicação."
    }

    items {
      name          = "COMPARTMENT_ID"
      default_value = var.compartment_id
      description   = "OCID do compartment que contém os DB Systems MySQL."
    }

    items {
      name          = "MYSQL_PRIMARY_REGION"
      default_value = var.mysql_primary_region
      description   = "Região do MySQL primary."
    }

    items {
      name          = "MYSQL_SECONDARY_REGION"
      default_value = var.mysql_secondary_region
      description   = "Região do MySQL secondary."
    }

    items {
      name          = "MYSQL_PRIMARY_HOST"
      default_value = var.mysql_primary_host
      description   = "Nome DNS privado do MySQL primary."
    }

    items {
      name          = "MYSQL_PRIMARY_PORT"
      default_value = "3306"
      description   = "Porta usada para acessar o MySQL primary."
    }

    items {
      name          = "MYSQL_OCI_AUTH_MODE"
      default_value = "resource_principal"
      description   = "Modo de autenticação OCI usado pelo bootstrap do MySQL."
    }

    items {
      name          = "MYSQL_PRIMARY_DB_SYSTEM_ID"
      default_value = var.mysql_primary_db_system_id
      description   = "OCID do MySQL DB System primary."
    }

    items {
      name          = "MYSQL_SECONDARY_DB_SYSTEM_ID"
      default_value = var.mysql_secondary_db_system_id
      description   = "OCID do MySQL DB System secondary."
    }

    items {
      name          = "MYSQL_ADMIN_CREDENTIALS_SECRET_ID"
      default_value = var.mysql_admin_credentials_secret_id
      description   = "OCID do Secret com as credenciais administrativas do MySQL."
    }

    items {
      name          = "MYSQL_REPLICATION_CREDENTIALS_SECRET_ID"
      default_value = var.mysql_replication_credentials_secret_id
      description   = "OCID do Secret com as credenciais de replicação do MySQL."
    }

    items {
      name          = "DATABASE_CREDENTIALS_SECRET_ID"
      default_value = var.user_service_database_credentials_secret_id
      description   = "OCID do Secret com as credenciais de banco do user-service."
    }

    items {
      name          = "USER_SERVICE_APP_ENV"
      default_value = "production"
      description   = "Ambiente usado pelo bootstrap do user-service."
    }

    items {
      name          = "USER_SERVICE_OCI_AUTH_MODE"
      default_value = "resource_principal"
      description   = "Modo de autenticação OCI usado pelo bootstrap do user-service."
    }

    items {
      name          = "USER_SERVICE_DATABASE_HOST"
      default_value = var.mysql_primary_host
      description   = "Nome DNS privado do MySQL usado pelo user-service."
    }

    items {
      name          = "USER_SERVICE_DATABASE_PORT"
      default_value = "3306"
      description   = "Porta do MySQL usada pelo bootstrap do user-service."
    }

    items {
      name          = "USER_SERVICE_DATABASE_NAME"
      default_value = "users"
      description   = "Nome do database pertencente ao user-service."
    }

    items {
      name          = "USER_SERVICE_MESSAGING_PROVIDER"
      default_value = "oci_queue"
      description   = "Provider de mensageria usado pelo user-service."
    }

    items {
      name          = "USER_SERVICE_JWT_KEY_PROVIDER"
      default_value = "oci"
      description   = "Provider das chaves JWT usado pelo user-service."
    }

    items {
      name          = "PIZZA_SERVICE_APP_ENV"
      default_value = "development"
      description   = "Ambiente usado pelo bootstrap do pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_PERSISTENCE_PROVIDER"
      default_value = "nosql"
      description   = "Provider de persistência usado pelo bootstrap do pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_NOSQL_PROVIDER"
      default_value = "oci"
      description   = "Provider NoSQL usado pelo bootstrap do pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_NOSQL_TABLE_NAME"
      default_value = "pizzas"
      description   = "Nome da tabela NoSQL usada pelo pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_OBJECTSTORAGE_PROVIDER"
      default_value = "oci"
      description   = "Provider de objetos usado pelo bootstrap do pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_OBJECTSTORAGE_BUCKET"
      default_value = "pizza-images"
      description   = "Nome do bucket de imagens usado pelo pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_OBJECTSTORAGE_WRITE_REGION"
      default_value = "sa-saopaulo-1"
      description   = "Região de escrita do Object Storage usada pelo pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_OCI_AUTH_MODE"
      default_value = "resource_principal"
      description   = "Modo de autenticação OCI usado pelo bootstrap do pizza-service."
    }

    items {
      name          = "DELIVERY_SERVICE_APP_ENV"
      default_value = "development"
      description   = "Ambiente usado pelo bootstrap do delivery-service."
    }

    items {
      name          = "DELIVERY_SERVICE_PERSISTENCE_PROVIDER"
      default_value = "nosql"
      description   = "Provider de persistência usado pelo bootstrap do delivery-service."
    }

    items {
      name          = "DELIVERY_SERVICE_NOSQL_PROVIDER"
      default_value = "oci"
      description   = "Provider NoSQL usado pelo bootstrap do delivery-service."
    }

    items {
      name          = "DELIVERY_SERVICE_NOSQL_TABLE_NAME"
      default_value = "delivery_areas"
      description   = "Nome da tabela NoSQL usada pelo delivery-service."
    }

    items {
      name          = "DELIVERY_SERVICE_OCI_AUTH_MODE"
      default_value = "resource_principal"
      description   = "Modo de autenticação OCI usado pelo bootstrap do delivery-service."
    }

    items {
      name          = "OKE_CLUSTER_ID"
      default_value = var.ingress_oke_cluster_id
      description   = "OCID do cluster OKE alvo da instalação do OCI Native Ingress Controller."
    }

    items {
      name          = "OCI_REGION"
      default_value = var.ingress_oci_region
      description   = "Região do cluster OKE alvo do Ingress."
    }

    items {
      name          = "OKE_LOAD_BALANCER_COMPARTMENT_ID"
      default_value = var.ingress_load_balancer_compartment_id
      description   = "OCID do compartment dos Load Balancers do Ingress."
    }

    items {
      name          = "OKE_LOAD_BALANCER_SUBNET_ID"
      default_value = var.ingress_load_balancer_subnet_id
      description   = "OCID da subnet dos Load Balancers do Ingress."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID"
      default_value = var.ingress_reserved_public_address_id
      description   = "OCID do endereço público reservado do Load Balancer."
    }

    items {
      name          = "DEPLOYMENT_ENVIRONMENT"
      default_value = var.ingress_deployment_environment
      description   = "Ambiente do overlay Kustomize do Ingress."
    }

    items {
      name          = "REGION_KEY"
      default_value = var.ingress_region_key
      description   = "Chave regional do overlay Kustomize do Ingress."
    }

    items {
      name          = "KUBERNETES_NAMESPACE"
      default_value = var.ingress_kubernetes_namespace
      description   = "Namespace Kubernetes do Ingress."
    }

    items {
      name          = "INGRESS_HOST"
      default_value = var.ingress_host
      description   = "Hostname público do Ingress."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_CLASS_NAME"
      default_value = var.ingress_class_name
      description   = "Nome da IngressClass do ambiente alvo."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_CLASS_PARAMETERS_NAME"
      default_value = var.ingress_class_parameters_name
      description   = "Nome do IngressClassParameters do ambiente alvo."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_POLICY"
      default_value = var.ingress_policy
      description   = "Política de balanceamento do Load Balancer."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT"
      default_value = var.ingress_http_listener_port
      description   = "Porta HTTP do listener."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT"
      default_value = var.ingress_listener_connection_idle_timeout
      description   = "Timeout de inatividade do listener."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS"
      default_value = var.ingress_healthcheck_interval_milliseconds
      description   = "Intervalo do health check."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS"
      default_value = var.ingress_healthcheck_timeout_milliseconds
      description   = "Timeout do health check."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES"
      default_value = var.ingress_healthcheck_retries
      description   = "Tentativas do health check."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS"
      default_value = var.ingress_min_bandwidth_mbps
      description   = "Largura de banda mínima do Load Balancer."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS"
      default_value = var.ingress_max_bandwidth_mbps
      description   = "Largura de banda máxima do Load Balancer."
    }

    items {
      name          = "OCI_AUTH_MODE"
      default_value = var.ingress_oci_auth_mode
      description   = "Modo de autenticação OCI usado pelo instalador."
    }

    items {
      name          = "OCI_NATIVE_INGRESS_AUTH_TYPE"
      default_value = var.ingress_controller_auth_type
      description   = "Tipo de autenticação do chart do controlador."
    }

  }
}

# Managed Build responsável por preparar a replicação regional do MySQL.
module "mysql" {
  source = "./mysql"

  build_pipeline_id = oci_devops_build_pipeline.bootstrap_ocipizza.id
  repository_id     = var.repository_id
  repository_url    = var.repository_url
  repository_branch = var.repository_branch
  private_subnet_id = var.private_subnet_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Managed Build responsável por preparar o banco do user-service. O stage só é
# iniciado depois que o bootstrap da replicação do MySQL termina com sucesso.
module "user_service" {
  source = "./user-service"

  build_pipeline_id    = oci_devops_build_pipeline.bootstrap_ocipizza.id
  predecessor_stage_id = module.mysql.build_stage_id
  repository_id        = var.repository_id
  repository_url       = var.repository_url
  repository_branch    = var.repository_branch
  private_subnet_id    = var.private_subnet_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Managed Build responsável pelo bootstrap do pizza-service.
module "pizza_service" {
  source = "./pizza-service"

  build_pipeline_id = oci_devops_build_pipeline.bootstrap_ocipizza.id
  repository_id     = var.repository_id
  repository_url    = var.repository_url
  repository_branch = var.repository_branch
  private_subnet_id = var.private_subnet_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Managed Build responsável pelo bootstrap do delivery-service.
module "delivery_service" {
  source = "./delivery-service"

  build_pipeline_id = oci_devops_build_pipeline.bootstrap_ocipizza.id
  repository_id     = var.repository_id
  repository_url    = var.repository_url
  repository_branch = var.repository_branch
  private_subnet_id = var.private_subnet_id

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}

# Managed Build responsável pela instalação standalone do OCI Native Ingress
# Controller e aplicação dos manifests parametrizados do Kustomize.
module "oci_native_ingress" {
  source = "./ingress-controllers/oci-native-ingress"

  build_pipeline_id = oci_devops_build_pipeline.bootstrap_ocipizza.id
  repository_id     = var.repository_id
  repository_url    = var.repository_url
  repository_branch = var.repository_branch
  private_subnet_id = var.private_subnet_id

  oke_cluster_id                    = var.ingress_oke_cluster_id
  oci_region                        = var.ingress_oci_region
  load_balancer_compartment_id      = var.ingress_load_balancer_compartment_id
  load_balancer_subnet_id           = var.ingress_load_balancer_subnet_id
  reserved_public_address_id        = var.ingress_reserved_public_address_id
  deployment_environment            = var.ingress_deployment_environment
  region_key                        = var.ingress_region_key
  kubernetes_namespace              = var.ingress_kubernetes_namespace
  ingress_host                      = var.ingress_host
  ingress_class_name                = var.ingress_class_name
  ingress_class_parameters_name     = var.ingress_class_parameters_name
  ingress_policy                    = var.ingress_policy
  http_listener_port                = var.ingress_http_listener_port
  listener_connection_idle_timeout  = var.ingress_listener_connection_idle_timeout
  healthcheck_interval_milliseconds = var.ingress_healthcheck_interval_milliseconds
  healthcheck_timeout_milliseconds  = var.ingress_healthcheck_timeout_milliseconds
  healthcheck_retries               = var.ingress_healthcheck_retries
  min_bandwidth_mbps                = var.ingress_min_bandwidth_mbps
  max_bandwidth_mbps                = var.ingress_max_bandwidth_mbps
  oci_auth_mode                     = var.ingress_oci_auth_mode
  controller_auth_type              = var.ingress_controller_auth_type

  build_runner_image         = "OL8_X86_64_STANDARD_10"
  build_runner_ocpus         = 2
  build_runner_memory_in_gbs = 4
}
