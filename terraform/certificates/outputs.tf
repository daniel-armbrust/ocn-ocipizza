#
# certificates/outputs.tf
#

output "certificate_names" {
  description = "Nomes dos certificados administrados pela Function por ambiente."
  value       = local.certificate_names
}
