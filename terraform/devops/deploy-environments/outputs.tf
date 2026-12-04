#
# devops/deploy-environments/outputs.tf
#

output "oke_gru_id" {
  description = "OCID do ambiente OCI DevOps que referencia o cluster OKE de GRU."
  value       = oci_devops_deploy_environment.oke_gru.id
}

# output "oke_vcp_id" {
#   description = "OCID do ambiente OCI DevOps que referencia o cluster OKE de VCP."
#   value       = oci_devops_deploy_environment.oke_vcp.id
# }
