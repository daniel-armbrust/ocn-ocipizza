#
# devops/ocipizza-pipeline/kubernetes/build-pipeline.tf
#

# Cria ou confirma os namespaces antes de aplicar Secrets ou instalar o Ingress.
resource "oci_devops_build_pipeline_stage" "namespaces" {
  for_each                  = local.environments
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "BUILD"
  display_name              = "prepare-kubernetes-namespaces-${each.key}"
  description               = "Prepara os namespaces Kubernetes do ambiente ${each.key}."

  build_pipeline_stage_predecessor_collection {
    items {
      id = var.build_pipeline_id
    }
  }

  build_source_collection {
    items {
      branch          = var.repository_branch
      connection_type = "DEVOPS_CODE_REPOSITORY"
      name            = local.build_source_name
      repository_id   = var.repository_id
      repository_url  = var.repository_url
    }
  }

  primary_build_source = local.build_source_name
  build_spec_file      = each.value.namespace_build_spec
  image                = var.build_runner_image

  build_runner_shape_config {
    build_runner_type = "CUSTOM"
    ocpus             = var.build_runner_ocpus
    memory_in_gbs     = var.build_runner_memory_in_gbs
  }

  private_access_config {
    network_channel_type = "SERVICE_VNIC_CHANNEL"
    subnet_id            = var.private_subnet_id
  }

  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}

# Lê os Secrets do Vault e os aplica nos namespaces dos serviços.
resource "oci_devops_build_pipeline_stage" "secrets" {
  for_each                  = local.environments
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "BUILD"
  display_name              = "configure-kubernetes-secrets-${each.key}"
  description               = "Configura os Secrets Kubernetes do ambiente ${each.key}."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.namespaces[each.key].id
    }
  }

  build_source_collection {
    items {
      branch          = var.repository_branch
      connection_type = "DEVOPS_CODE_REPOSITORY"
      name            = local.build_source_name
      repository_id   = var.repository_id
      repository_url  = var.repository_url
    }
  }

  primary_build_source = local.build_source_name
  build_spec_file      = each.value.secrets_build_spec
  image                = var.build_runner_image

  build_runner_shape_config {
    build_runner_type = "CUSTOM"
    ocpus             = var.build_runner_ocpus
    memory_in_gbs     = var.build_runner_memory_in_gbs
  }

  private_access_config {
    network_channel_type = "SERVICE_VNIC_CHANNEL"
    subnet_id            = var.private_subnet_id
  }

  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}

# Instala somente o controlador. Os manifests de Ingress da aplicação são
# aplicados posteriormente, depois que os serviços estiverem implantados.
resource "oci_devops_build_pipeline_stage" "ingress" {
  for_each                  = local.environments
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "BUILD"
  display_name              = "install-oci-native-ingress-${each.key}"
  description               = "Instala o OCI Native Ingress Controller no ambiente ${each.key}."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.secrets[each.key].id
    }

    items {
      id = var.certificate_stage_id
    }
  }

  build_source_collection {
    items {
      branch          = var.repository_branch
      connection_type = "DEVOPS_CODE_REPOSITORY"
      name            = local.build_source_name
      repository_id   = var.repository_id
      repository_url  = var.repository_url
    }
  }

  primary_build_source = local.build_source_name
  build_spec_file      = each.value.ingress_build_spec
  image                = var.build_runner_image

  build_runner_shape_config {
    build_runner_type = "CUSTOM"
    ocpus             = var.build_runner_ocpus
    memory_in_gbs     = var.build_runner_memory_in_gbs
  }

  private_access_config {
    network_channel_type = "SERVICE_VNIC_CHANNEL"
    subnet_id            = var.private_subnet_id
  }

  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}

# Publica os manifests renderizados no Artifact Registry para uso posterior.
resource "oci_devops_build_pipeline_stage" "deliver_ingress_manifests" {
  for_each                  = local.environments
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "DELIVER_ARTIFACT"
  display_name              = "deliver-oci-native-ingress-manifests-${each.key}"
  description               = "Publica os manifests renderizados do Ingress de ${each.key}."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.ingress[each.key].id
    }
  }

  deliver_artifact_collection {
    items {
      artifact_id   = oci_devops_deploy_artifact.ingress_crd[each.key].id
      artifact_name = "ocipizza-ingress-${each.key}-crd"
    }

    items {
      artifact_id   = oci_devops_deploy_artifact.ingress_manifest["${each.key}_gru"].id
      artifact_name = "ocipizza-ingress-${each.key}-gru"
    }

    items {
      artifact_id   = oci_devops_deploy_artifact.ingress_manifest["${each.key}_vcp"].id
      artifact_name = "ocipizza-ingress-${each.key}-vcp"
    }
  }
}
