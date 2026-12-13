#
# devops/ocipizza-pipeline/kubernetes/deploy-artifacts.tf
#

# Os manifests são renderizados no Build Pipeline e aplicados pelo Deployment
# Pipeline somente depois que os serviços da aplicação estiverem disponíveis.
locals {
  ingress_manifest_artifacts = {
    homol_gru = {
      name = "ocipizza-ingress-manifest-homol-gru"
      path = "ocipizza-pipeline/kubernetes/homol/gru/manifest.yaml"
    }
    homol_vcp = {
      name = "ocipizza-ingress-manifest-homol-vcp"
      path = "ocipizza-pipeline/kubernetes/homol/vcp/manifest.yaml"
    }
    prod_gru = {
      name = "ocipizza-ingress-manifest-prod-gru"
      path = "ocipizza-pipeline/kubernetes/prod/gru/manifest.yaml"
    }
    prod_vcp = {
      name = "ocipizza-ingress-manifest-prod-vcp"
      path = "ocipizza-pipeline/kubernetes/prod/vcp/manifest.yaml"
    }
  }
}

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
