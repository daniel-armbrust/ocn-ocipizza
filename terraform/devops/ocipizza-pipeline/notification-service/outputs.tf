#
# devops/ocipizza-pipeline/notification-service/outputs.tf
#

/* output "homol_stage_id" {
  description = "OCID do stage de homologação do serviço."
  value       = oci_devops_deploy_stage.homol.id
}
*/

output "prod_stage_id" {
  description = "OCID do stage de produção do serviço."
  value       = oci_devops_deploy_stage.prod.id
}

output "build_stage_id" {
  description = "OCID do stage de build do serviço no pipeline completo."
  value       = oci_devops_build_pipeline_stage.build.id
}

output "deliver_stage_id" {
  description = "OCID do stage de entrega do serviço no pipeline completo."
  value       = oci_devops_build_pipeline_stage.deliver_manifests.id
}
