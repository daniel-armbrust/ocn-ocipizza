#
# devops/ocipizza-pipeline/kubernetes/outputs.tf
#

output "namespace_stage_ids" {
  description = "IDs dos stages que preparam os namespaces por ambiente."
  value       = { for environment, stage in oci_devops_build_pipeline_stage.namespaces : environment => stage.id }
}

output "secrets_stage_ids" {
  description = "IDs dos stages que configuram os Secrets por ambiente."
  value       = { for environment, stage in oci_devops_build_pipeline_stage.secrets : environment => stage.id }
}

output "ingress_stage_ids" {
  description = "IDs dos stages que instalam o OCI Native Ingress por ambiente."
  value       = { for environment, stage in oci_devops_build_pipeline_stage.ingress : environment => stage.id }
}

output "ingress_manifest_artifact_ids" {
  description = "IDs dos artefatos de manifesto do Ingress por ambiente e região."
  value       = { for key, artifact in oci_devops_deploy_artifact.ingress_manifest : key => artifact.id }
}

output "ingress_crd_artifact_ids" {
  description = "IDs dos artefatos do CRD do OCI Native Ingress por ambiente."
  value       = { for environment, artifact in oci_devops_deploy_artifact.ingress_crd : environment => artifact.id }
}

output "ingress_manifest_delivery_stage_ids" {
  description = "IDs dos stages que publicam os manifests do Ingress."
  value       = { for environment, stage in oci_devops_build_pipeline_stage.deliver_ingress_manifests : environment => stage.id }
}

output "ingress_deploy_stage_ids" {
  description = "IDs dos stages que aplicam o Ingress no OKE de GRU."
  value = {
    crd   = oci_devops_deploy_stage.ingress_crd.id
    homol = oci_devops_deploy_stage.ingress_homol_gru.id
    prod  = oci_devops_deploy_stage.ingress_prod_gru.id
  }
}
