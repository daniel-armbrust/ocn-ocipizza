#
# devops/pizza-service/deploy-artifact.tf
#

# Artefato de container que representa a imagem persistida no OCIR.
resource "oci_devops_deploy_artifact" "pizza_service_image" {
  project_id                 = var.project_id
  display_name               = local.output_artifact_name
  description                = "Imagem de container do pizza-service publicada pelo Managed Build."
  deploy_artifact_type       = "DOCKER_IMAGE"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "OCIR"
    image_uri                   = "${var.container_repository_url}:$${BUILDRUN_HASH}"
  }
}

# Artefatos Kubernetes renderizados pelo Kustomize para cada ambiente e região.
resource "oci_devops_deploy_artifact" "pizza_service_manifest_homol_gru" {
  project_id                 = var.project_id
  display_name               = local.manifest_homol_gru_name
  description                = "Manifesto Kustomize do pizza-service para homologação em GRU."
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "GENERIC_ARTIFACT"
    repository_id               = var.manifest_repository_id
    deploy_artifact_path        = "pizza-service/homol/gru/manifest.yaml"
    deploy_artifact_version     = "$${BUILDRUN_HASH}"
  }
}

resource "oci_devops_deploy_artifact" "pizza_service_manifest_homol_vcp" {
  project_id                 = var.project_id
  display_name               = local.manifest_homol_vcp_name
  description                = "Manifesto Kustomize do pizza-service para homologação em VCP."
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "GENERIC_ARTIFACT"
    repository_id               = var.manifest_repository_id
    deploy_artifact_path        = "pizza-service/homol/vcp/manifest.yaml"
    deploy_artifact_version     = "$${BUILDRUN_HASH}"
  }
}

resource "oci_devops_deploy_artifact" "pizza_service_manifest_prod_gru" {
  project_id                 = var.project_id
  display_name               = local.manifest_prod_gru_name
  description                = "Manifesto Kustomize do pizza-service para produção em GRU."
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "GENERIC_ARTIFACT"
    repository_id               = var.manifest_repository_id
    deploy_artifact_path        = "pizza-service/prod/gru/manifest.yaml"
    deploy_artifact_version     = "$${BUILDRUN_HASH}"
  }
}

resource "oci_devops_deploy_artifact" "pizza_service_manifest_prod_vcp" {
  project_id                 = var.project_id
  display_name               = local.manifest_prod_vcp_name
  description                = "Manifesto Kustomize do pizza-service para produção em VCP."
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "GENERIC_ARTIFACT"
    repository_id               = var.manifest_repository_id
    deploy_artifact_path        = "pizza-service/prod/vcp/manifest.yaml"
    deploy_artifact_version     = "$${BUILDRUN_HASH}"
  }
}
