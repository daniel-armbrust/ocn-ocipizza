# devops/bootstrap/ingress-controllers/oci-native-ingress/outputs.tf

output "build_stage_id" {
  description = "OCID do Managed Build stage do OCI Native Ingress Controller."
  value       = oci_devops_build_pipeline_stage.install_oci_native_ingress.id
}
