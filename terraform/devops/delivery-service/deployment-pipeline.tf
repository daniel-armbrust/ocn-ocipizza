#
# devops/delivery-service/deployment-pipeline.tf
#

/* Pipeline e stage de homologação temporariamente desabilitados por limite de recursos.
resource "oci_devops_deploy_pipeline" "delivery_service_homol" {
  project_id   = var.project_id
  display_name = local.deploy_pipeline_homol_name
  description  = "Implanta o delivery-service no ambiente de homologação do OKE de GRU."

  deploy_pipeline_parameters {
    items {
      name          = "DELIVERY_SERVICE_LOG_ID_GRU"
      default_value = var.delivery_service_log_id_gru
      description   = "OCID do log customizado usado pelo delivery-service em GRU."
    }
  }
}
*/

/*
resource "oci_devops_deploy_stage" "delivery_service_homol_gru" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.delivery_service_homol.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-delivery-service-homol-gru"
  description        = "Implanta o delivery-service em homologação no OKE de GRU."

  deploy_stage_predecessor_collection {
    items { id = oci_devops_deploy_pipeline.delivery_service_homol.id }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.manifest_homol_gru.id]
  namespace                               = "ocipizza-homol"

  rollback_policy {
    policy_type = "AUTOMATED_STAGE_ROLLBACK_POLICY"
  }
}
*/

resource "oci_devops_deploy_pipeline" "delivery_service_prod" {
  project_id   = var.project_id
  display_name = local.deploy_pipeline_prod_name
  description  = "Implanta o delivery-service no ambiente de produção do OKE de GRU."

  deploy_pipeline_parameters {
    items {
      name          = "DELIVERY_SERVICE_LOG_ID_GRU"
      default_value = var.delivery_service_log_id_gru
      description   = "OCID do log customizado usado pelo delivery-service em GRU."
    }
  }
}

resource "oci_devops_deploy_stage" "delivery_service_prod_approval" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.delivery_service_prod.id
  deploy_stage_type  = "MANUAL_APPROVAL"
  display_name       = "approve-delivery-service-prod"
  description        = "Aprovação manual necessária antes do deployment de produção."

  deploy_stage_predecessor_collection {
    items { id = oci_devops_deploy_pipeline.delivery_service_prod.id }
  }

  approval_policy {
    approval_policy_type         = "COUNT_BASED_APPROVAL"
    number_of_approvals_required = var.number_of_approvals_required
  }
}

resource "oci_devops_deploy_stage" "delivery_service_prod_gru" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.delivery_service_prod.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-delivery-service-prod-gru"
  description        = "Implanta o delivery-service em produção no OKE de GRU."

  deploy_stage_predecessor_collection {
    items { id = oci_devops_deploy_stage.delivery_service_prod_approval.id }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.manifest_prod_gru.id]
  namespace                               = "ocipizza-prod"

  rollback_policy {
    policy_type = "AUTOMATED_STAGE_ROLLBACK_POLICY"
  }
}
