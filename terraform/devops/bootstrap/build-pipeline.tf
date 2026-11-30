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
