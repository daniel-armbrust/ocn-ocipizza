#
# devops/admin-service/deploy-pipeline-prod.tf
#

# Pipeline de produção do admin-service.
resource "oci_devops_deploy_pipeline" "admin_service_prod" {
  project_id   = var.project_id
  display_name = local.deploy_pipeline_prod_name
  description  = "Implanta o admin-service no ambiente de produção do OKE de GRU."

  deploy_pipeline_parameters {
    items {
      name          = "ADMIN_SERVICE_LOG_ID_GRU"
      default_value = var.admin_service_log_id_gru
      description   = "OCID do log customizado usado pelo admin-service em GRU."
    }

    items {
      name          = "ADMIN_SERVICE_LOG_ID_VCP"
      default_value = var.admin_service_log_id_vcp
      description   = "OCID do log customizado usado pelo admin-service em VCP."
    }
  }
}

# Exige aprovação manual antes de alterar o ambiente de produção.
resource "oci_devops_deploy_stage" "admin_service_prod_approval" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.admin_service_prod.id
  deploy_stage_type  = "MANUAL_APPROVAL"
  display_name       = "approve-admin-service-prod"
  description        = "Aprovação manual necessária antes do deployment de produção."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_pipeline.admin_service_prod.id
    }
  }

  approval_policy {
    approval_policy_type         = "COUNT_BASED_APPROVAL"
    number_of_approvals_required = 1
  }
}

# Aplica o manifesto de produção depois da aprovação.
resource "oci_devops_deploy_stage" "admin_service_prod_gru" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.admin_service_prod.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-admin-service-prod-gru"
  description        = "Implanta o admin-service em produção no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_stage.admin_service_prod_approval.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.admin_service_manifest_prod_gru.id]
  namespace                               = "ocipizza-prod"

  rollback_policy {
    policy_type = "AUTOMATED_STAGE_ROLLBACK_POLICY"
  }
}

# resource "oci_devops_deploy_stage" "admin_service_prod_vcp" {
#   deploy_pipeline_id = oci_devops_deploy_pipeline.admin_service_prod.id
#   deploy_stage_type  = "OKE_DEPLOYMENT"
#   display_name       = "deploy-admin-service-prod-vcp"
#   description        = "Implanta o admin-service em produção no OKE de VCP."
#
#   deploy_stage_predecessor_collection {
#     items {
#       id = oci_devops_deploy_stage.admin_service_prod_approval.id
#     }
#   }
#
#   oke_cluster_deploy_environment_id       = var.oke_vcp_deploy_environment_id
#   kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.admin_service_manifest_prod_vcp.id]
#   namespace                               = "ocipizza-prod"
#
#   rollback_policy {
#     policy_type = "AUTOMATED_STAGE_ROLLBACK_POLICY"
#   }
# }
