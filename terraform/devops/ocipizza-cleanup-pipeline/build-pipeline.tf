#
# devops/ocipizza-cleanup-pipeline/build-pipeline.tf
#

# Pipeline destrutivo que remove os recursos Kubernetes criados pela pipeline
# de preparação do OCI Pizza.
resource "oci_devops_build_pipeline" "this" {
  project_id   = var.project_id
  display_name = "ocipizza-cleanup-pipeline"
  description  = "Remove os recursos Kubernetes do OCI Pizza em GRU e VCP."

  build_pipeline_parameters {
    dynamic "items" {
      for_each = local.cleanup_pipeline_parameters

      content {
        name          = items.value.name
        default_value = items.value.default_value
        description   = items.value.description
      }
    }
  }
}

# Executa o Build Spec que remove Ingress, controlador e namespaces.
resource "oci_devops_build_pipeline_stage" "cleanup" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "BUILD"
  display_name              = "cleanup-kubernetes"
  description               = "Remove os recursos Kubernetes de produção e homologação em GRU e VCP."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline.this.id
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
  build_spec_file      = "kubernetes/cleanup/build_spec.yaml"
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
