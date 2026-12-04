# devops/kubernetes/ingress-controllers/outputs.tf

output "build_pipeline_id" {
  description = "OCID da Build Pipeline Kubernetes."
  value       = oci_devops_build_pipeline.oci_native_ingress.id
}

output "build_stage_id" {
  description = "OCIDs dos Managed Build stages por ambiente."
  value = {
    for environment, stage in oci_devops_build_pipeline_stage.install_oci_native_ingress : environment => stage.id
  }
}
