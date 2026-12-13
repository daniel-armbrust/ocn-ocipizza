#
# devops/build-pipelines/admin-service/build-pipeline.tf
#

resource "oci_devops_build_pipeline" "this" {
  project_id   = var.project_id
  display_name = "admin-service"
  description  = "Build, testes e publicação do admin-service."

  build_pipeline_parameters {
    items {
      name          = "OCI_AUTH_MODE"
      default_value = var.oci_auth_mode
      description   = "Modo de autenticação OCI fornecido externamente ao build."
    }
  }
}

resource "oci_devops_build_pipeline_stage" "build" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "BUILD"
  display_name              = "build-admin-service"
  description               = "Valida, testa e constrói a imagem do admin-service."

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

resource "oci_devops_build_pipeline_stage" "deliver_image" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "DELIVER_ARTIFACT"
  display_name              = "deliver-admin-service-image"
  description               = "Publica a imagem do admin-service no OCIR."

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

resource "oci_devops_build_pipeline_stage" "deliver_manifests" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "DELIVER_ARTIFACT"
  display_name              = "deliver-admin-service-manifests"
  description               = "Publica os manifestos do admin-service no Artifact Registry."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.deliver_image.id
    }
  }

  deliver_artifact_collection {
    items {
      artifact_id   = oci_devops_deploy_artifact.manifest_homol_gru.id
      artifact_name = local.manifest_homol_gru_name
    }

    items {
      artifact_id   = oci_devops_deploy_artifact.manifest_prod_gru.id
      artifact_name = local.manifest_prod_gru_name
    }
  }
}

# Quando VCP for habilitado, adicione aqui os artefatos manifest_homol_vcp e
# manifest_prod_vcp ao deliver_artifact_collection acima.
