#
# devops/ocipizza-cleanup-pipeline/outputs.tf
#

output "build_pipeline_id" {
  description = "OCID do pipeline ocipizza-cleanup-pipeline."
  value       = oci_devops_build_pipeline.this.id
}

output "build_stage_id" {
  description = "OCID do Managed Build stage de cleanup."
  value       = oci_devops_build_pipeline_stage.cleanup.id
}
