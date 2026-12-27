#
# devops/ocipizza-pipeline/build-pipeline.tf
#

# Pipeline orquestrador da aplicação OCI Pizza.
resource "oci_devops_build_pipeline" "this" {
  project_id   = var.project_id
  display_name = local.pipeline_name
  description  = "Prepara o Kubernetes e realiza o deployment completo do OCI Pizza."

  build_pipeline_parameters {
    items {
      name          = "VAULT_ID"
      default_value = var.vault_id
      description   = "OCID do Vault que contém os Secrets usados pelos serviços Kubernetes."
    }

    items {
      name          = "OCI_AUTH_MODE"
      default_value = var.oci_auth_mode
      description   = "Modo de autenticação OCI usado na renderização dos manifestos."
    }

    items {
      name          = "OCI_DEVOPS_AUTH_MODE"
      default_value = var.devops_oci_auth_mode
      description   = "Modo de autenticação OCI usado pelo pipeline para acessar a API do OCI DevOps."
    }

    items {
      name          = "COMPARTMENT_ID"
      default_value = var.compartment_id
      description   = "OCID do compartment que contém os recursos usados pelos bootstraps."
    }

    items {
      name          = "FUNCTION_REGION"
      default_value = var.certificate_renewer_region
      description   = "Região da Function que gera os certificados TLS."
    }

    items {
      name          = "CERTIFICATE_PIPELINE_ID"
      default_value = var.certificate_renewer_build_pipeline_id
      description   = "OCID do pipeline que constrói e provisiona a Function de certificados."
    }

    items {
      name          = "NOSQL_COMPARTMENT_ID"
      default_value = var.compartment_id
      description   = "OCID do compartment que contém as tabelas OCI NoSQL."
    }

    items {
      name          = "MYSQL_PRIMARY_REGION"
      default_value = "sa-saopaulo-1"
      description   = "Região do DB System MySQL primário."
    }

    items {
      name          = "MYSQL_SECONDARY_REGION"
      default_value = "sa-vinhedo-1"
      description   = "Região do DB System MySQL secundário."
    }

    items {
      name          = "MYSQL_PRIMARY_HOST"
      default_value = var.mysql_primary_host
      description   = "Endereço privado do endpoint MySQL primário usado pelo canal de replicação."
    }

    items {
      name          = "MYSQL_PRIMARY_PORT"
      default_value = "3306"
      description   = "Porta usada para acessar o MySQL primário."
    }

    items {
      name          = "MYSQL_OCI_AUTH_MODE"
      default_value = "resource_principal"
      description   = "Modo de autenticação OCI usado pelo bootstrap do MySQL."
    }

    items {
      name          = "MYSQL_PRIMARY_DB_SYSTEM_ID"
      default_value = var.mysql_primary_db_system_id
      description   = "OCID do DB System MySQL primário."
    }

    items {
      name          = "MYSQL_SECONDARY_DB_SYSTEM_ID"
      default_value = var.mysql_secondary_db_system_id
      description   = "OCID do DB System MySQL secundário."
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
      default_value = "mysql-write.ocipizza.internal"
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
      description   = "Nome do database do user-service."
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
      description   = "Provider de persistência usado pelo pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_NOSQL_PROVIDER"
      default_value = "oci"
      description   = "Provider NoSQL usado pelo pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_NOSQL_TABLE_NAME"
      default_value = "pizzas"
      description   = "Nome da tabela NoSQL usada pelo pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_OBJECTSTORAGE_PROVIDER"
      default_value = "oci"
      description   = "Provider de objetos usado pelo pizza-service."
    }

    items {
      name          = "PIZZA_SERVICE_OBJECTSTORAGE_BUCKET"
      default_value = "pizza-images"
      description   = "Nome do bucket usado pelo pizza-service."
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
      description   = "Provider de persistência usado pelo delivery-service."
    }

    items {
      name          = "DELIVERY_SERVICE_NOSQL_PROVIDER"
      default_value = "oci"
      description   = "Provider NoSQL usado pelo delivery-service."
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

    dynamic "items" {
      for_each = local.kubernetes_pipeline_parameters

      content {
        name          = items.value.name
        default_value = items.value.default_value
        description   = items.value.description
      }
    }
  }
}
