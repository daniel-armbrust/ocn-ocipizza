#
# devops/build-pipelines/admin-service/outputs.tf
#

output "build_pipeline_id" {
  value = oci_devops_build_pipeline.this.id
}

output "image_artifact_id" {
  value = oci_devops_deploy_artifact.image.id
}

output "manifest_artifact_ids" {
  value = {
    homol_gru = oci_devops_deploy_artifact.manifest_homol_gru.id
    prod_gru  = oci_devops_deploy_artifact.manifest_prod_gru.id
  }
}
