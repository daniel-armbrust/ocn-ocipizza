# devops/ocipizza-pipeline/frontend-service.tf
#

resource "oci_devops_build_pipeline_stage" "frontend_service_build" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "BUILD"
  display_name              = "build-frontend-service"
  description               = "Valida, testa e constrói a imagem do frontend-service."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline.this.id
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
  build_spec_file      = "services/frontend-service/build_spec.yaml"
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

resource "oci_devops_build_pipeline_stage" "frontend_service_deliver" {
  build_pipeline_id         = oci_devops_build_pipeline.this.id
  build_pipeline_stage_type = "DELIVER_ARTIFACT"
  display_name              = "deliver-frontend-service-artifacts"
  description               = "Publica a imagem e os manifestos do frontend-service."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.frontend_service_build.id
    }
  }

  deliver_artifact_collection {
    items {
      artifact_id   = var.frontend_service_image_artifact_id
      artifact_name = "frontend-service-image"
    }

    items {
      artifact_id   = var.frontend_service_manifest_artifact_ids["homol_gru"]
      artifact_name = "frontend-service-manifest-homol-gru"
    }

    items {
      artifact_id   = var.frontend_service_manifest_artifact_ids["prod_gru"]
      artifact_name = "frontend-service-manifest-prod-gru"
    }
  }
}
