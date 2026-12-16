#
# devops/notification-service/deployment-pipeline-prod.tf
#

# Pipeline de produção: exige aprovação manual antes do manifesto.
resource "oci_devops_deploy_pipeline" "prod" {
  project_id   = var.project_id
  display_name = local.deploy_pipeline_prod_name
  description  = "Implanta o notification-service em produção no OKE de GRU."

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

resource "oci_devops_deploy_stage" "prod_approval" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.prod.id
  deploy_stage_type  = "MANUAL_APPROVAL"
  display_name       = "approve-notification-service-prod"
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
  display_name       = "deploy-notification-service-prod-gru"
  description        = "Implanta o notification-service em produção no OKE de GRU."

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
