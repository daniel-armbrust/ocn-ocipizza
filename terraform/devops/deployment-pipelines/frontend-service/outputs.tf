#
# devops/deployment-pipelines/frontend-service/outputs.tf
#

output "homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do frontend-service."
  value       = oci_devops_deploy_pipeline.frontend_service_homol.id
}

output "prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do frontend-service."
  value       = oci_devops_deploy_pipeline.frontend_service_prod.id
}
