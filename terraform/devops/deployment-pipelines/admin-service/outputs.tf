#
# devops/deployment-pipelines/admin-service/outputs.tf
#

output "homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do admin-service."
  value       = oci_devops_deploy_pipeline.admin_service_homol.id
}

output "prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do admin-service."
  value       = oci_devops_deploy_pipeline.admin_service_prod.id
}
