# devops/kubernetes/ingress-controllers/build-pipeline.tf

# Pipeline independente para instalação e atualização dos Ingress Controllers.
resource "oci_devops_build_pipeline" "oci_native_ingress" {
  project_id   = var.project_id
  display_name = "kubernetes"
  description  = "Pipeline dos componentes Kubernetes da aplicação OCI Pizza."

  build_pipeline_parameters {
    dynamic "items" {
      for_each = local.ingress_pipeline_parameters

      content {
        name          = items.value.name
        default_value = items.value.default_value
        description   = items.value.description
      }
    }
  }
}

# Instala o controlador standalone e aplica o overlay Kustomize do destino selecionado.
resource "oci_devops_build_pipeline_stage" "install_oci_native_ingress" {
  for_each                  = toset(["prod", "homol"])
  build_pipeline_id         = oci_devops_build_pipeline.oci_native_ingress.id
  build_pipeline_stage_type = "BUILD"
  display_name              = "install-oci-native-ingress-${each.key}"
  description               = "Instala o OCI Native Ingress Controller em GRU e VCP no ambiente ${each.key}."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline.oci_native_ingress.id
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
  build_spec_file      = local.build_spec_files[each.key]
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

  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds * 2
}
