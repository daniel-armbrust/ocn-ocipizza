# devops/fn-certificate-renewer/build-pipeline.tf
#

# Pipeline que valida o código e constrói a imagem da Function.
resource "oci_devops_build_pipeline" "this" {
  project_id   = var.project_id
  display_name = "fn-certificate-renewer"
  description  = "Build e publicação da imagem da Function fn-certificate-renewer."

  build_pipeline_parameters {
    items {
      name          = "OCI_AUTH_MODE"
      default_value = var.oci_auth_mode
      description   = "Modo de autenticação OCI fornecido ao build."
    }
  }
}

# Managed Build que executa o Build Spec versionado no repositório.
resource "oci_devops_build_pipeline_stage" "build" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "BUILD"
  display_name              = "build-fn-certificate-renewer"
  description               = "Valida o código e constrói a imagem da Function."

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
  build_spec_file      = local.build_spec_file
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

# Entrega a imagem produzida pelo build no repositório OCIR privado.
resource "oci_devops_build_pipeline_stage" "deliver_image" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "DELIVER_ARTIFACT"
  display_name              = "deliver-fn-certificate-renewer-image"
  description               = "Publica a imagem da Function no OCIR."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.build.id
    }
  }

  deliver_artifact_collection {
    items {
      artifact_id   = oci_devops_deploy_artifact.image.id
      artifact_name = local.output_artifact_name
    }
  }
}
