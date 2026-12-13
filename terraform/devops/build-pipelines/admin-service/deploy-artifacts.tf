#
# devops/build-pipelines/admin-service/deploy-artifacts.tf
#

resource "oci_devops_deploy_artifact" "image" {
  project_id                 = var.project_id
  display_name               = local.output_artifact_name
  description                = "Imagem do admin-service publicada no OCIR."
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
  description                = "Manifesto do admin-service para homologação em GRU."
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "GENERIC_ARTIFACT"
    repository_id               = var.manifest_repository_id
    deploy_artifact_path        = "admin-service/homol/gru/manifest.yaml"
    deploy_artifact_version     = "$${BUILDRUN_HASH}"
  }
}

resource "oci_devops_deploy_artifact" "manifest_prod_gru" {
  project_id                 = var.project_id
  display_name               = local.manifest_prod_gru_name
  description                = "Manifesto do admin-service para produção em GRU."
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "GENERIC_ARTIFACT"
    repository_id               = var.manifest_repository_id
    deploy_artifact_path        = "admin-service/prod/gru/manifest.yaml"
    deploy_artifact_version     = "$${BUILDRUN_HASH}"
  }
}

# Artefatos de VCP serão habilitados junto com o ambiente de deployment OKE
# correspondente. Até lá, os manifestos são publicados somente para GRU.
# resource "oci_devops_deploy_artifact" "manifest_homol_vcp" {
#   project_id                 = var.project_id
#   display_name               = "admin-service-manifest-homol-vcp"
#   description                = "Manifesto do admin-service para homologação em VCP."
#   deploy_artifact_type       = "KUBERNETES_MANIFEST"
#   argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"
#
#   deploy_artifact_source {
#     deploy_artifact_source_type = "GENERIC_ARTIFACT"
#     repository_id               = var.manifest_repository_id
#     deploy_artifact_path        = "admin-service/homol/vcp/manifest.yaml"
#     deploy_artifact_version     = "$${BUILDRUN_HASH}"
#   }
# }

# resource "oci_devops_deploy_artifact" "manifest_prod_vcp" {
#   project_id                 = var.project_id
#   display_name               = "admin-service-manifest-prod-vcp"
#   description                = "Manifesto do admin-service para produção em VCP."
#   deploy_artifact_type       = "KUBERNETES_MANIFEST"
#   argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"
#
#   deploy_artifact_source {
#     deploy_artifact_source_type = "GENERIC_ARTIFACT"
#     repository_id               = var.manifest_repository_id
#     deploy_artifact_path        = "admin-service/prod/vcp/manifest.yaml"
#     deploy_artifact_version     = "$${BUILDRUN_HASH}"
#   }
# }
