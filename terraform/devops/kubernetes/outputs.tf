#
# terraform/devops/kubernetes/outputs.tf
#

output "build_pipeline_id" {
  description = "OCID da Build Pipeline Kubernetes."
  value       = oci_devops_build_pipeline.kubernetes.id
}

output "build_stage_id" {
  description = "OCIDs dos Managed Build stages de namespaces e Ingress."
  value = merge(
    { for environment, stage_id in module.namespaces.stage_ids : "namespaces_${environment}" => stage_id },
    module.ingress_controllers.stage_ids,
  )
}
