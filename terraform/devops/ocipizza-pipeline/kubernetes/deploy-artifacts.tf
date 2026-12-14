#
# devops/ocipizza-pipeline/kubernetes/deploy-artifacts.tf
#

resource "oci_devops_deploy_artifact" "ingress_manifest" {
  for_each = local.ingress_manifest_artifacts

  project_id                 = var.project_id
  display_name               = each.value.name
  description                = "Manifesto do OCI Native Ingress para ${each.key}."
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  argument_substitution_mode = "SUBSTITUTE_PLACEHOLDERS"

  deploy_artifact_source {
    deploy_artifact_source_type = "GENERIC_ARTIFACT"
    repository_id               = var.manifest_repository_id
    deploy_artifact_path        = each.value.path
    deploy_artifact_version     = "$${BUILDRUN_HASH}"
  }
}

resource "oci_devops_deploy_artifact" "ingress_crd" {
  for_each = local.ingress_crd_artifacts

  project_id                 = var.project_id
  display_name               = each.value.name
  description                = "CRD do OCI Native Ingress para ${each.key}."
  deploy_artifact_type       = "KUBERNETES_MANIFEST"
  argument_substitution_mode = "NONE"

  deploy_artifact_source {
    deploy_artifact_source_type = "GENERIC_ARTIFACT"
    repository_id               = var.manifest_repository_id
    deploy_artifact_path        = each.value.path
    deploy_artifact_version     = "$${BUILDRUN_HASH}"
  }
}
