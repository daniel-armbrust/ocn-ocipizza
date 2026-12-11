#
# devops/outputs.tf
#

output "project_id" {
  description = "OCID do projeto OCI DevOps do OCI Pizza."
  value       = oci_devops_project.ocipizza.id
}

output "github_connection_id" {
  description = "OCID da conexão externa do OCI DevOps com o GitHub."
  value       = oci_devops_connection.github_ocipizza.id
}

output "github_repository_url" {
  description = "URL do repositório GitHub espelhado pelo OCI DevOps."
  value       = local.github_repository_url
}

output "kubernetes_build_pipeline_id" {
  description = "OCID da Build Pipeline Kubernetes."
  value       = module.kubernetes_build_pipeline.build_pipeline_id
}

output "kubernetes_cleanup_build_pipeline_id" {
  description = "OCID da pipeline kubernetes-cleanup."
  value       = module.kubernetes_cleanup_build_pipeline.build_pipeline_id
}

output "mirrored_repository_id" {
  description = "OCID do repositório do OCI DevOps que espelha o GitHub."
  value       = oci_devops_repository.ocipizza.id
}

output "mirrored_repository_http_url" {
  description = "URL HTTP do mirror hospedado no OCI Code Repository."
  value       = oci_devops_repository.ocipizza.http_url
}

output "oke_gru_deploy_environment_id" {
  description = "OCID do ambiente OCI DevOps do cluster OKE de GRU."
  value       = module.deploy_environments.oke_gru_id
}

output "admin_service_homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do admin-service."
  value       = module.admin_service_build_pipeline.homol_deploy_pipeline_id
}

output "admin_service_prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do admin-service."
  value       = module.admin_service_build_pipeline.prod_deploy_pipeline_id
}

# O ambiente de VCP permanece desabilitado temporariamente.
# output "oke_vcp_deploy_environment_id" {
#   description = "OCID do ambiente OCI DevOps do cluster OKE de VCP."
#   value       = module.deploy_environments.oke_vcp_id
# }
