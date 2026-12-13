#
# devops/deployment-pipelines/frontend-service/deployment-pipeline-homol.tf
#

# Homologação é implantada sem aprovação manual.
resource "oci_devops_deploy_pipeline" "frontend_service_homol" {
  project_id   = var.project_id
  display_name = local.deploy_pipeline_homol_name
  description  = "Implanta o frontend-service no ambiente de homologação do OKE de GRU."

  deploy_pipeline_parameters {
    items {
      name          = "FRONTEND_SERVICE_LOG_ID_GRU"
      default_value = var.frontend_service_log_id_gru
      description   = "OCID do log customizado usado pelo frontend-service em GRU."
    }
  }
}

resource "oci_devops_deploy_stage" "frontend_service_homol_gru" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.frontend_service_homol.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-frontend-service-homol-gru"
  description        = "Implanta o frontend-service em homologação no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_pipeline.frontend_service_homol.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [var.manifest_artifact_ids["homol_gru"]]
  namespace                               = "ocipizza-homol"

  rollback_policy {
    policy_type = "AUTOMATED_STAGE_ROLLBACK_POLICY"
  }
}

# O ambiente de VCP será habilitado quando o respectivo deployment environment
# estiver disponível.
# resource "oci_devops_deploy_stage" "frontend_service_homol_vcp" { ... }
