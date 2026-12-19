#
# functions/outputs.tf
#

output "application_id" {
  description = "OCID da Application compartilhada do OCI Functions."
  value       = oci_functions_application.this.id
}

output "application_name" {
  description = "Nome da Application compartilhada do OCI Functions."
  value       = oci_functions_application.this.display_name
}
