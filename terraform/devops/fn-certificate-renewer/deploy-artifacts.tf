# devops/fn-certificate-renewer/deploy-artifacts.tf
#

# Artefato Docker consumido pelo estágio de entrega da pipeline.
resource "oci_devops_deploy_artifact" "image" {
  project_id                 = var.project_id
  display_name               = local.output_artifact_name
  description                = "Imagem da Function fn-certificate-renewer publicada no OCIR."
  deploy_artifact_type       = "DOCKER_IMAGE"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "OCIR"
    image_uri                   = "${var.container_repository_url}:$${BUILDRUN_HASH}"
  }
}
