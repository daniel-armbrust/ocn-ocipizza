#
# devops/kubernetes/namespaces/build-stage.tf
#

# Cria os namespaces da aplicação antes dos demais stages Kubernetes.
resource "oci_devops_build_pipeline_stage" "create_namespaces" {
  for_each                  = toset(["prod", "homol"])
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "BUILD"
  display_name              = "create-kubernetes-namespaces-${each.key}"
  description               = "Cria o namespace de ${each.key} nos clusters GRU e VCP."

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

  # O Build Spec aplica os manifests namespace.yaml do ambiente nos dois clusters.
  build_spec_file = local.build_spec_files[each.key]

  primary_build_source = local.build_source_name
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
