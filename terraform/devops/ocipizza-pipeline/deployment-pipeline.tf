#
# devops/ocipizza-pipeline/deployment-pipeline.tf
#

# Deployment Pipeline usado exclusivamente pelo fluxo completo da aplicação.
resource "oci_devops_deploy_pipeline" "ocipizza" {
  project_id   = var.project_id
  display_name = "deploy-ocipizza"
  description  = "Implanta os serviços da aplicação OCI Pizza sem aprovação manual."

  deploy_pipeline_parameters {
    items {
      name          = "USER_SERVICE_JWT_PRIVATE_KEY_SECRET_ID_GRU"
      default_value = var.user_service_jwt_private_key_secret_id_gru
      description   = "OCID do Secret Vault usado para carregar a chave privada JWT do user-service em GRU."
    }

    items {
      name          = "NOSQL_COMPARTMENT_ID"
      default_value = var.compartment_id
      description   = "OCID do compartment que contém as tabelas NoSQL da aplicação."
    }

    items {
      name          = "EMAIL_DELIVERY_COMPARTMENT_ID"
      default_value = var.compartment_id
      description   = "OCID do compartment que contém os recursos do OCI Email Delivery."
    }

    items {
      name          = "NOTIFICATION_QUEUE_ID_GRU"
      default_value = var.notification_queue_id_gru
      description   = "OCID da fila OCI Queue usada pelo notification-service em GRU."
    }

    items {
      name          = "OBJECTSTORAGE_NAMESPACE"
      default_value = var.objectstorage_namespace
      description   = "Namespace Object Storage usado pelos repositórios OCI da aplicação."
    }

    items {
      name          = "ADMIN_SERVICE_LOG_ID_GRU"
      default_value = var.admin_service_log_id_gru
      description   = "OCID do log customizado usado pelo admin-service em GRU."
    }

    items {
      name          = "FRONTEND_SERVICE_LOG_ID_GRU"
      default_value = var.frontend_service_log_id_gru
      description   = "OCID do log customizado usado pelo frontend-service em GRU."
    }

    items {
      name          = "DELIVERY_SERVICE_LOG_ID_GRU"
      default_value = var.delivery_service_log_id_gru
      description   = "OCID do log customizado usado pelo delivery-service em GRU."
    }

    items {
      name          = "NOTIFICATION_SERVICE_LOG_ID_GRU"
      default_value = var.notification_service_log_id_gru
      description   = "OCID do log customizado usado pelo notification-service em GRU."
    }

    items {
      name          = "ORDER_SERVICE_LOG_ID_GRU"
      default_value = var.order_service_log_id_gru
      description   = "OCID do log customizado usado pelo order-service em GRU."
    }

    items {
      name          = "PIZZA_SERVICE_LOG_ID_GRU"
      default_value = var.pizza_service_log_id_gru
      description   = "OCID do log customizado usado pelo pizza-service em GRU."
    }

    items {
      name          = "USER_SERVICE_LOG_ID_GRU"
      default_value = var.user_service_log_id_gru
      description   = "OCID do log customizado usado pelo user-service em GRU."
    }
  }
}

# Dispara o único Deployment Pipeline do fluxo completo depois que todos os
# serviços tiverem publicado seus artefatos e os bootstraps terminarem.
resource "oci_devops_build_pipeline_stage" "deploy_ocipizza" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "TRIGGER_DEPLOYMENT_PIPELINE"
  display_name              = "deploy-ocipizza"
  description               = "Dispara o deployment completo da aplicação OCI Pizza."

  build_pipeline_stage_predecessor_collection {
    items {
      id = module.admin_service_deployment.deliver_stage_id
    }

    items {
      id = module.frontend_service_deployment.deliver_stage_id
    }

    items {
      id = module.delivery_service_deployment.deliver_stage_id
    }

    items {
      id = module.notification_service_deployment.deliver_stage_id
    }

    items {
      id = module.order_service_deployment.deliver_stage_id
    }

    items {
      id = module.pizza_service_deployment.deliver_stage_id
    }

    items {
      id = module.user_service_deployment.deliver_stage_id
    }

    items {
      id = module.kubernetes.ingress_manifest_delivery_stage_ids["prod"]
    }

    items {
      id = module.bootstrap.mysql_stage_id
    }

    items {
      id = module.bootstrap.user_service_stage_id
    }

    items {
      id = module.bootstrap.pizza_service_stage_id
    }

    items {
      id = module.bootstrap.delivery_service_stage_id
    }

    items {
      id = module.fn_certificate_renewer.certificate_stage_id
    }
  }

  deploy_pipeline_id             = oci_devops_deploy_pipeline.ocipizza.id
  # O trigger precisa transmitir BUILDRUN_HASH para localizar os artefatos
  # publicados pela execução atual do Build Pipeline.
  is_pass_all_parameters_enabled = true
}
