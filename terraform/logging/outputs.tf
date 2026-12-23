#
# logging/outputs.tf
#

output "log_group_id" {
  description = "OCID do grupo regional de logs da aplicação."
  value       = oci_logging_log_group.this.id
}

output "log_ids" {
  description = "OCIDs dos logs dos microsserviços por nome."
  value = {
    for name, log in oci_logging_log.service : name => log.id
  }
}

output "functions_log_id" {
  description = "OCID do Service Log de invocação do OCI Functions, quando habilitado."
  value       = var.enable_functions_log ? oci_logging_log.functions[0].id : null
}

output "functions_log_ids" {
  description = "OCIDs dos Service Logs de invocação das Applications do OCI Functions."
  value       = var.enable_functions_log ? [for log in oci_logging_log.functions : log.id] : []
}
