#
# devops/ocipizza-pipeline/notification-service/deployment.tf
#

/* Stage de homologação temporariamente desabilitado por limite de recursos.
resource "oci_devops_deploy_stage" "homol" {
  deploy_pipeline_id = var.deploy_pipeline_id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-${var.service_name}-homol-gru"
  description        = "Implanta o ${var.service_name} em homologação no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = var.deploy_pipeline_id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [var.manifest_artifact_ids["homol_gru"]]
  namespace                               = "ocipizza-homol"
}
*/

resource "oci_devops_deploy_stage" "prod" {
  deploy_pipeline_id = var.deploy_pipeline_id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-${var.service_name}-prod-gru"
  description        = "Implanta o ${var.service_name} em produção no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = var.deploy_pipeline_id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [var.manifest_artifact_ids["prod_gru"]]
  namespace                               = "ocipizza-prod"
}
