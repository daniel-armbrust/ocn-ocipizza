#
# devops/notification-service/deployment-pipeline-homol.tf
#

/* Pipeline de homologação temporariamente desabilitado por limite de recursos.
resource "oci_devops_deploy_pipeline" "homol" {
  project_id   = var.project_id
  display_name = local.deploy_pipeline_homol_name
  description  = "Implanta o notification-service em homologação no OKE de GRU."

  deploy_pipeline_parameters {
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
      name          = "NOTIFICATION_SERVICE_LOG_ID_GRU"
      default_value = var.notification_service_log_id_gru
      description   = "OCID do log do notification-service em GRU."
    }
  }
}
*/

/*
resource "oci_devops_deploy_stage" "homol_gru" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.homol.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-notification-service-homol-gru"
  description        = "Implanta o notification-service em homologação no OKE de GRU."

  deploy_stage_predecessor_collection {
    items { 
      id = oci_devops_deploy_pipeline.homol.id 
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.manifest_homol_gru.id]
  namespace                               = "ocipizza-homol"

  rollback_policy {
    policy_type = "AUTOMATED_STAGE_ROLLBACK_POLICY"
  }
}
*/
