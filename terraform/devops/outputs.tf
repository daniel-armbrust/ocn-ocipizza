#
# devops/outputs.tf
#

output "project_id" {
  value = oci_devops_project.ocipizza.id
}

output "github_connection_id" {
  value = oci_devops_connection.github_ocipizza.id
}

output "github_repository_url" {
  value = local.github_repository_url
}

output "mirrored_repository_id" {
  value = oci_devops_repository.ocipizza.id
}

output "mirrored_repository_http_url" {
  value = oci_devops_repository.ocipizza.http_url
}

output "oke_gru_deploy_environment_id" {
  value = oci_devops_deploy_environment.oke_gru.id
}

output "admin_service_build_pipeline_id" {
  value = module.admin_service_build_pipeline.build_pipeline_id
}

output "admin_service_homol_deploy_pipeline_id" {
  value = module.admin_service_deployment_pipeline.homol_deploy_pipeline_id
}

output "admin_service_prod_deploy_pipeline_id" {
  value = module.admin_service_deployment_pipeline.prod_deploy_pipeline_id
}

output "frontend_service_build_pipeline_id" {
  description = "OCID do Build Pipeline do frontend-service."
  value       = module.frontend_service_build_pipeline.build_pipeline_id
}

output "frontend_service_homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do frontend-service."
  value       = module.frontend_service_deployment_pipeline.homol_deploy_pipeline_id
}

output "frontend_service_prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do frontend-service."
  value       = module.frontend_service_deployment_pipeline.prod_deploy_pipeline_id
}

output "ocipizza_pipeline_id" {
  description = "OCID do pipeline orquestrador da aplicação OCI Pizza."
  value       = module.ocipizza_pipeline.build_pipeline_id
}

output "ocipizza_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline completo da aplicação OCI Pizza."
  value       = module.ocipizza_pipeline.deploy_pipeline_id
}

output "ocipizza_cleanup_pipeline_id" {
  description = "OCID do pipeline de cleanup do OCI Pizza."
  value       = module.ocipizza_cleanup_pipeline.build_pipeline_id
}
