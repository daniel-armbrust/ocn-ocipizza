# devops/ocipizza-pipeline/fn-certificate-renewer/build-pipeline.tf
#

# Executa o pipeline da Function e invoca produção e homologação em sequência.
resource "oci_devops_build_pipeline_stage" "invoke" {
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "BUILD"
  display_name              = "generate-fn-certificate-renewer-certificates"
  description               = "Gera ou renova os certificados TLS de produção e homologação."

  build_pipeline_stage_predecessor_collection {
    items {
      id = var.build_pipeline_id
    }
  }

  build_source_collection {
    items {
      branch          = var.repository_branch
      connection_type = "DEVOPS_CODE_REPOSITORY"
      name            = "ocipizza-source"
      repository_id   = var.repository_id
      repository_url  = var.repository_url
    }
  }

  primary_build_source = "ocipizza-source"
  build_spec_file      = "functions/fn-certificate-renewer/build-specs/invoke_build_spec.yaml"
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

  # O stage aguarda o pipeline filho completo, incluindo build e provisionamento.
  stage_execution_timeout_in_seconds = max(var.stage_execution_timeout_in_seconds, 3600)
}
