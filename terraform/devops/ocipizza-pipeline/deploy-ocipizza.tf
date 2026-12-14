# devops/ocipizza-pipeline/deploy-ocipizza.tf
#

# Deployment Pipeline usado exclusivamente pelo fluxo completo da aplicação.
resource "oci_devops_deploy_pipeline" "ocipizza" {
  project_id   = var.project_id
  display_name = "deploy-ocipizza"
  description  = "Implanta os serviços da aplicação OCI Pizza sem aprovação manual."

  deploy_pipeline_parameters {
    items {
      name          = "ADMIN_SERVICE_LOG_ID_GRU"
      default_value = var.admin_service_log_id_gru
      description   = "OCID do log customizado usado pelo admin-service em GRU."
    }

    items {
      name          = "FRONTEND_SERVICE_LOG_ID_GRU"
      default_value = var.frontend_service_log_id_gru
      description   = "OCID do log customizado usado pelo frontend-service em GRU."
    }
  }
}

# Registra o CRD antes que o OCI DevOps tente validar IngressClassParameters.
# Esse stage é separado porque o Deployment Pipeline valida os tipos do
# manifesto antes de aplicá-lo no cluster.
resource "oci_devops_deploy_stage" "ingress_crd" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.ocipizza.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "apply-oci-native-ingress-crd-gru"
  description        = "Registra o CRD IngressClassParameters no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_pipeline.ocipizza.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [module.kubernetes.ingress_crd_artifact_ids["homol"]]
}

# Os serviços de homologação podem ser implantados em paralelo.
resource "oci_devops_deploy_stage" "admin_service_homol" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.ocipizza.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-admin-service-homol-gru"
  description        = "Implanta o admin-service em homologação no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_stage.ingress_crd.id
    }

    items {
      id = oci_devops_deploy_pipeline.ocipizza.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [var.admin_service_manifest_artifact_ids["homol_gru"]]
  namespace                               = "ocipizza-homol"
}

resource "oci_devops_deploy_stage" "frontend_service_homol" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.ocipizza.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-frontend-service-homol-gru"
  description        = "Implanta o frontend-service em homologação no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_stage.ingress_crd.id
    }

    items {
      id = oci_devops_deploy_pipeline.ocipizza.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [var.frontend_service_manifest_artifact_ids["homol_gru"]]
  namespace                               = "ocipizza-homol"
}

# A produção começa somente depois que os dois serviços terminarem em homol.
resource "oci_devops_deploy_stage" "admin_service_prod" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.ocipizza.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-admin-service-prod-gru"
  description        = "Implanta o admin-service em produção no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_stage.ingress_crd.id
    }

    items {
      id = oci_devops_deploy_stage.admin_service_homol.id
    }

    items {
      id = oci_devops_deploy_stage.frontend_service_homol.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [var.admin_service_manifest_artifact_ids["prod_gru"]]
  namespace                               = "ocipizza-prod"
}

resource "oci_devops_deploy_stage" "frontend_service_prod" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.ocipizza.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "deploy-frontend-service-prod-gru"
  description        = "Implanta o frontend-service em produção no OKE de GRU."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_stage.ingress_crd.id
    }

    items {
      id = oci_devops_deploy_stage.admin_service_homol.id
    }

    items {
      id = oci_devops_deploy_stage.frontend_service_homol.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [var.frontend_service_manifest_artifact_ids["prod_gru"]]
  namespace                               = "ocipizza-prod"
}

# O Ingress só é aplicado depois que os serviços do ambiente estiverem
# implantados, permitindo que o controlador encontre os backends existentes.
resource "oci_devops_deploy_stage" "ingress_homol_gru" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.ocipizza.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "apply-oci-native-ingress-homol-gru"
  description        = "Aplica o Ingress de homologação depois dos serviços."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_stage.admin_service_homol.id
    }

    items {
      id = oci_devops_deploy_stage.frontend_service_homol.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [module.kubernetes.ingress_manifest_artifact_ids["homol_gru"]]
  namespace                               = "ocipizza-homol"
}

resource "oci_devops_deploy_stage" "ingress_prod_gru" {
  deploy_pipeline_id = oci_devops_deploy_pipeline.ocipizza.id
  deploy_stage_type  = "OKE_DEPLOYMENT"
  display_name       = "apply-oci-native-ingress-prod-gru"
  description        = "Aplica o Ingress de produção depois dos serviços."

  deploy_stage_predecessor_collection {
    items {
      id = oci_devops_deploy_stage.admin_service_prod.id
    }

    items {
      id = oci_devops_deploy_stage.frontend_service_prod.id
    }
  }

  oke_cluster_deploy_environment_id       = var.oke_gru_deploy_environment_id
  kubernetes_manifest_deploy_artifact_ids = [module.kubernetes.ingress_manifest_artifact_ids["prod_gru"]]
  namespace                               = "ocipizza-prod"
}

# OKE de VCP será adicionado como novos stages quando o ambiente de deployment
# regional estiver habilitado.
