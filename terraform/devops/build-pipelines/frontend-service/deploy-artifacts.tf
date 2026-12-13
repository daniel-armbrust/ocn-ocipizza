#
# devops/build-pipelines/frontend-service/deploy-artifacts.tf
#

resource "oci_devops_deploy_artifact" "image" {
  project_id                 = var.project_id
  display_name               = local.output_artifact_name
  description                = "Imagem do frontend-service publicada no OCIR."
  deploy_artifact_type       = "DOCKER_IMAGE"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "OCIR"
    image_uri                   = "${var.container_repository_url}:$${BUILDRUN_HASH}"
  }
}

resource "oci_devops_deploy_artifact" "manifest_homol_gru" {
  project_id                 = var.project_id
  display_name               = local.manifest_homol_gru_name
  description                = "Manifesto do frontend-service para homologação em GRU."
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "GENERIC_ARTIFACT"
    repository_id               = var.manifest_repository_id
    deploy_artifact_path        = "frontend-service/homol/gru/manifest.yaml"
    deploy_artifact_version     = "$${BUILDRUN_HASH}"
  }
}

resource "oci_devops_deploy_artifact" "manifest_prod_gru" {
  project_id                 = var.project_id
  display_name               = local.manifest_prod_gru_name
  description                = "Manifesto do frontend-service para produção em GRU."
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "GENERIC_ARTIFACT"
    repository_id               = var.manifest_repository_id
    deploy_artifact_path        = "frontend-service/prod/gru/manifest.yaml"
    deploy_artifact_version     = "$${BUILDRUN_HASH}"
  }
}

# Os artefatos de VCP serão habilitados quando o ambiente de deployment OKE
# correspondente estiver ativo.
# resource "oci_devops_deploy_artifact" "manifest_homol_vcp" { ... }
# resource "oci_devops_deploy_artifact" "manifest_prod_vcp" { ... }
