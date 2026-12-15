#
# devops/ocipizza-pipeline/bootstrap/outputs.tf
#

output "mysql_stage_id" {
  description = "OCID do stage de bootstrap do MySQL."
  value       = oci_devops_build_pipeline_stage.mysql.id
}

output "user_service_stage_id" {
  description = "OCID do stage de bootstrap do user-service."
  value       = oci_devops_build_pipeline_stage.user_service.id
}

output "pizza_service_stage_id" {
  description = "OCID do stage de bootstrap do pizza-service."
  value       = oci_devops_build_pipeline_stage.pizza_service.id
}

output "delivery_service_stage_id" {
  description = "OCID do stage de bootstrap do delivery-service."
  value       = oci_devops_build_pipeline_stage.delivery_service.id
}
