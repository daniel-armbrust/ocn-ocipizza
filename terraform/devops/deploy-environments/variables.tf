#
# devops/deploy-environments/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospedará os ambientes de deployment."
  type        = string
}

variable "oke_gru_cluster_id" {
  description = "OCID do cluster OKE de GRU."
  type        = string
}

variable "oke_vcp_cluster_id" {
  description = "OCID do cluster OKE de VCP."
  type        = string
}

variable "oke_gru_deploy_environment_subnet_id" {
  description = "Subnet privada usada pelo canal de rede do ambiente OKE de GRU."
  type        = string
}

variable "oke_vcp_deploy_environment_subnet_id" {
  description = "Subnet privada usada pelo canal de rede do ambiente OKE de VCP."
  type        = string
}

variable "network_channel_type" {
  description = "Tipo do canal de rede usado pelo OCI DevOps para alcançar os clusters privados."
  type        = string
  default     = "PRIVATE_ENDPOINT_CHANNEL"

  validation {
    condition = contains([
      "PRIVATE_ENDPOINT_CHANNEL",
      "SERVICE_VNIC_CHANNEL",
    ], var.network_channel_type)
    error_message = "network_channel_type deve ser PRIVATE_ENDPOINT_CHANNEL ou SERVICE_VNIC_CHANNEL."
  }
}
