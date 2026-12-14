#
# bastion/outputs.tf
#

output "bastion_id" {
  description = "OCID do Bastion regional."
  value       = oci_bastion_bastion.this.id
}

output "bastion_private_endpoint_ip" {
  description = "Endereço privado do endpoint do Bastion."
  value       = oci_bastion_bastion.this.private_endpoint_ip_address
}

output "kubernetes_api_port_forward_session_id" {
  description = "OCID da sessão de port-forward do Kubernetes API Server."
  value       = oci_bastion_session.kubernetes_api_port_forward.id
}

output "kubernetes_api_port_forward_ssh_metadata" {
  description = "Metadados SSH para conectar à sessão de port-forward."
  value       = oci_bastion_session.kubernetes_api_port_forward.ssh_metadata
  sensitive   = true
}
