#
# devops/admin-service/outputs.tf
#

output "build_pipeline_id" {
  description = "OCID da build pipeline do admin-service."
  value       = oci_devops_build_pipeline.admin_service.id
}

output "build_stage_id" {
  description = "OCID do Managed Build stage do admin-service."
  value       = oci_devops_build_pipeline_stage.build_admin_service.id
}

output "container_artifact_id" {
  description = "OCID do artefato de imagem do admin-service no OCI DevOps."
  value       = oci_devops_deploy_artifact.admin_service_image.id
}

output "deliver_artifact_stage_id" {
  description = "OCID do stage que publica a imagem do admin-service no OCIR."
  value       = oci_devops_build_pipeline_stage.deliver_admin_service_image.id
}

output "manifest_artifact_ids" {
  description = "OCIDs dos artefatos de manifestos Kustomize do admin-service."
  value = {
    homol_gru = oci_devops_deploy_artifact.admin_service_manifest_homol_gru.id
    homol_vcp = oci_devops_deploy_artifact.admin_service_manifest_homol_vcp.id
    prod_gru  = oci_devops_deploy_artifact.admin_service_manifest_prod_gru.id
    prod_vcp  = oci_devops_deploy_artifact.admin_service_manifest_prod_vcp.id
  }
}

output "deliver_manifests_stage_id" {
  description = "OCID do stage que publica os manifestos Kustomize no Artifact Registry."
  value       = oci_devops_build_pipeline_stage.deliver_admin_service_manifests.id
}

output "homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do admin-service."
  value       = oci_devops_deploy_pipeline.admin_service_homol.id
}

output "prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do admin-service."
  value       = oci_devops_deploy_pipeline.admin_service_prod.id
}

output "trigger_homol_deployment_stage_id" {
  description = "OCID do stage que dispara o Deployment Pipeline de homologação."
  value       = oci_devops_build_pipeline_stage.trigger_admin_service_homol_deployment.id
}

output "trigger_prod_deployment_stage_id" {
  description = "OCID do stage que dispara o Deployment Pipeline de produção."
  value       = oci_devops_build_pipeline_stage.trigger_admin_service_prod_deployment.id
}
