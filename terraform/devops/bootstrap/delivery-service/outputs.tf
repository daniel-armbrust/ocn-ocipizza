#
# devops/bootstrap/delivery-service/outputs.tf
#

output "build_stage_id" {
  description = "OCID do Managed Build stage de bootstrap do delivery-service."
  value       = oci_devops_build_pipeline_stage.bootstrap_delivery_service.id
}
