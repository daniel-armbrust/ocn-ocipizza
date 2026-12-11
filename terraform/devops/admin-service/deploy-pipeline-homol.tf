#
# devops/admin-service/deploy-pipeline-homol.tf
#

# Pipeline de homologação do admin-service, sem aprovação manual.
resource "oci_devops_deploy_pipeline" "admin_service_homol" {
  project_id   = var.project_id
  display_name = local.deploy_pipeline_homol_name
  description  = "Implanta o admin-service no ambiente de homologação do OKE de GRU."
}

# Aplica o manifesto de homologação no namespace correspondente.
resource "oci_devops_deploy_stage" "admin_service_homol_gru" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.admin_service_homol.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-admin-service-homol-gru"
  description        = "Implanta o admin-service em homologação no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_pipeline.admin_service_homol.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.admin_service_manifest_homol_gru.id]
  namespace                               = "ocipizza-homol"

  rollback_policy {
    policy_type = "AUTOMATED_STAGE_ROLLBACK_POLICY"
  }
}

# resource "oci_devops_deploy_stage" "admin_service_homol_vcp" {
#   deploy_pipeline_id = oci_devops_deploy_pipeline.admin_service_homol.id
#   deploy_stage_type  = "OKE_DEPLOYMENT"
#   display_name       = "deploy-admin-service-homol-vcp"
#   description        = "Implanta o admin-service em homologação no OKE de VCP."
#
#   deploy_stage_predecessor_collection {
#     items {
#       id = oci_devops_deploy_pipeline.admin_service_homol.id
#     }
#   }
#
#   oke_cluster_deploy_environment_id       = var.oke_vcp_deploy_environment_id
#   kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.admin_service_manifest_homol_vcp.id]
#   namespace                               = "ocipizza-homol"
#
#   rollback_policy {
#     policy_type = "AUTOMATED_STAGE_ROLLBACK_POLICY"
#   }
# }
