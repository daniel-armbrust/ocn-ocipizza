#
# devops/ocipizza-pipeline/kubernetes/deployment.tf
#

# Registra o CRD antes que o OCI DevOps valide os manifests do Ingress.
resource "oci_devops_deploy_stage" "ingress_crd" {
  deploy_pipeline_id = var.deploy_pipeline_id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "apply-oci-native-ingress-crd-gru"
  description        = "Registra o CRD IngressClassParameters no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = var.deploy_pipeline_id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.ingress_crd["homol"].id]
}

/* Aplica o Ingress de homologação depois dos serviços e do CRD.
resource "oci_devops_deploy_stage" "ingress_homol_gru" {
  deploy_pipeline_id = var.deploy_pipeline_id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "apply-oci-native-ingress-homol-gru"
  description        = "Aplica o Ingress de homologação depois dos serviços."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_stage.ingress_crd.id
    }

    dynamic "items" {
      for_each = var.service_homol_stage_ids
      content {
        id = items.value
      }
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.ingress_manifest["homol_gru"].id]
  namespace                               = "ocipizza-homol"
}
*/

# Aplica o Ingress de produção depois dos serviços e do CRD.
resource "oci_devops_deploy_stage" "ingress_prod_gru" {
  deploy_pipeline_id = var.deploy_pipeline_id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "apply-oci-native-ingress-prod-gru"
  description        = "Aplica o Ingress de produção depois dos serviços."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_stage.ingress_crd.id
    }

    dynamic "items" {
      for_each = var.service_prod_stage_ids
      content {
        id = items.value
      }
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [oci_devops_deploy_artifact.ingress_manifest["prod_gru"].id]
  namespace                               = "ocipizza-prod"
}
