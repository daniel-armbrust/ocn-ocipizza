#
# devops/build-pipelines/frontend-service/outputs.tf
#

output "build_pipeline_id" {
  description = "OCID do Build Pipeline do frontend-service."
  value       = oci_devops_build_pipeline.this.id
}

output "image_artifact_id" {
  description = "OCID do artefato de imagem do frontend-service."
  value       = oci_devops_deploy_artifact.image.id
}

output "manifest_artifact_ids" {
  description = "OCIDs dos artefatos de manifesto do frontend-service."
  value = {
    homol_gru = oci_devops_deploy_artifact.manifest_homol_gru.id
    prod_gru  = oci_devops_deploy_artifact.manifest_prod_gru.id
  }
}
