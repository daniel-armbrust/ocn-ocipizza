#
# devops/delivery-service/deployment-pipeline-homol.tf
#

/* Pipeline e stage de homologação temporariamente desabilitados por limite de recursos.
resource "oci_devops_deploy_pipeline" "delivery_service_homol" {
  project_id   = var.project_id
  display_name = local.deploy_pipeline_homol_name
  description  = "Implanta o delivery-service no ambiente de homologação do OKE de GRU."

  deploy_pipeline_parameters {
    items {
      name          = "NOSQL_COMPARTMENT_ID"
      default_value = var.compartment_id
      description   = "OCID do compartment que contém a tabela NoSQL do delivery-service."
    }

    items {
      name          = "DELIVERY_SERVICE_LOG_ID_GRU"
      default_value = var.delivery_service_log_id_gru
      description   = "OCID do log customizado usado pelo delivery-service em GRU."
    }
  }
}

resource "oci_devops_deploy_stage" "delivery_service_homol_gru" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.delivery_service_homol.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-delivery-service-homol-gru"
  description        = "Implanta o delivery-service em homologação no OKE de GRU."

  deploy_stage_predecessor_collection {
    items { 
      id = oci_devops_deploy_pipeline.delivery_service_homol.id 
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
