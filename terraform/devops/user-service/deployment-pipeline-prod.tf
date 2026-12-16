#
# devops/user-service/deployment-pipeline-prod.tf
#

# Pipeline de produção: exige aprovação manual antes do manifesto.
resource "oci_devops_deploy_pipeline" "prod" {
  project_id   = var.project_id
  display_name = local.deploy_pipeline_prod_name
  description  = "Implanta o user-service em produção no OKE de GRU."

  deploy_pipeline_parameters {
    items {
      name          = "USER_SERVICE_JWT_PRIVATE_KEY_SECRET_ID_GRU"
      default_value = var.user_service_jwt_private_key_secret_id_gru
      description   = "OCID do Secret Vault usado para carregar a chave privada JWT do user-service em GRU."
    }

    items {
      name          = "NOTIFICATION_QUEUE_ID_GRU"
      default_value = var.notification_queue_id_gru
      description   = "OCID da fila OCI Queue usada pelo user-service em GRU."
    }

    items {
      name          = "USER_SERVICE_LOG_ID_GRU"
      default_value = var.user_service_log_id_gru
      description   = "OCID do log customizado usado pelo user-service em GRU."
    }
  }
}

resource "oci_devops_deploy_stage" "prod_approval" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.prod.id
  deploy_stage_type  = "MANUAL_APPROVAL"
  display_name       = "approve-user-service-prod"
  description        = "Aprovação manual necessária antes do deployment de produção."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_pipeline.prod.id
    }
  }

  approval_policy {
    approval_policy_type         = "COUNT_BASED_APPROVAL"
    number_of_approvals_required = var.number_of_approvals_required
  }
}

resource "oci_devops_deploy_stage" "prod_gru" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.prod.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-user-service-prod-gru"
  description        = "Implanta o user-service em produção no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_stage.prod_approval.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.manifest_prod_gru.id]
  namespace                               = "ocipizza-prod"

  rollback_policy {
    policy_type = "AUTOMATED_STAGE_ROLLBACK_POLICY"
  }
}
