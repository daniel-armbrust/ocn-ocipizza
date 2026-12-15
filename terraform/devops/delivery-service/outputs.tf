#
# devops/delivery-service/outputs.tf
#

output "build_pipeline_id" {
  description = "OCID do Build Pipeline independente do delivery-service."
  value       = oci_devops_build_pipeline.this.id
}

output "image_artifact_id" {
  description = "OCID do artefato de imagem do delivery-service."
  value       = oci_devops_deploy_artifact.image.id
}

output "manifest_artifact_ids" {
  description = "OCIDs dos artefatos de manifesto do delivery-service."
  value = {
    homol_gru = oci_devops_deploy_artifact.manifest_homol_gru.id
    prod_gru  = oci_devops_deploy_artifact.manifest_prod_gru.id
  }
}

output "manifest_delivery_stage_id" {
  description = "OCID do stage que publica os manifestos do delivery-service."
  value       = oci_devops_build_pipeline_stage.deliver_manifests.id
}

/* output "homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do delivery-service."
  value       = oci_devops_deploy_pipeline.delivery_service_homol.id
}
*/

output "prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do delivery-service."
  value       = oci_devops_deploy_pipeline.delivery_service_prod.id
}
