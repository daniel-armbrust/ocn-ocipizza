#
# devops/ocipizza-pipeline/outputs.tf
#

output "build_pipeline_id" {
  description = "OCID do pipeline orquestrador da aplicação OCI Pizza."
  value       = oci_devops_build_pipeline.this.id
}

output "deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline completo da aplicação OCI Pizza."
  value       = oci_devops_deploy_pipeline.ocipizza.id
}
