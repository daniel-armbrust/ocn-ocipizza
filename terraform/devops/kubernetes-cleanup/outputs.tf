#
# devops/kubernetes-cleanup/outputs.tf
#

output "build_pipeline_id" {
  description = "OCID da pipeline kubernetes-cleanup."
  value       = oci_devops_build_pipeline.kubernetes_cleanup.id
}

output "build_stage_id" {
  description = "OCID do Managed Build stage de cleanup."
  value       = oci_devops_build_pipeline_stage.cleanup_kubernetes.id
}
