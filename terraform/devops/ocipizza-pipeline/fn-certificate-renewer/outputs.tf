# devops/ocipizza-pipeline/fn-certificate-renewer/outputs.tf
#

output "certificate_stage_id" {
  description = "OCID do stage que gera os certificados da aplicação."
  value       = oci_devops_build_pipeline_stage.invoke.id
}
