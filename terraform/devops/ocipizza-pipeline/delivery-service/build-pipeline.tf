# 
# devops/ocipizza-pipeline/delivery-service/application.tf
# 

resource "oci_devops_build_pipeline_stage" "build" {
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "BUILD"
  display_name              = "build-${var.service_name}"
  description               = "Valida, testa e constrói a imagem do ${var.service_name}."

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
  build_spec_file      = "services/${var.service_name}/build_spec.yaml"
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
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "DELIVER_ARTIFACT"
  display_name              = "deliver-${var.service_name}-image"
  description               = "Publica a imagem do ${var.service_name} no OCIR."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.build.id
    }
  }

  deliver_artifact_collection {
    items {
      artifact_id   = var.image_artifact_id
      artifact_name = "${var.service_name}-image"
    }
  }
}

resource "oci_devops_build_pipeline_stage" "deliver_manifests" {
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "DELIVER_ARTIFACT"
  display_name              = "deliver-${var.service_name}-manifests"
  description               = "Publica os manifestos do ${var.service_name} no Artifact Registry."

  build_pipeline_stage_predecessor_collection {
    items { 
      id = oci_devops_build_pipeline_stage.deliver_image.id 
    }
  }

  deliver_artifact_collection {
    items {
      artifact_id   = var.manifest_artifact_ids["homol_gru"]
      artifact_name = "${var.service_name}-manifest-homol-gru"
    }

    items {
      artifact_id   = var.manifest_artifact_ids["prod_gru"]
      artifact_name = "${var.service_name}-manifest-prod-gru"
    }
  }
}
