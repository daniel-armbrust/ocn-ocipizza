#
# devops/deployment-pipelines/admin-service/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospeda os pipelines do admin-service."
  type        = string
}

variable "oke_gru_deploy_environment_id" {
  description = "OCID do ambiente OCI DevOps que referencia o cluster OKE de GRU."
  type        = string
}

# variable "oke_vcp_deploy_environment_id" {
#   description = "OCID do ambiente OCI DevOps que referencia o cluster OKE de VCP."
#   type        = string
# }

variable "admin_service_log_id_gru" {
  description = "OCID do log customizado usado pelo admin-service em GRU."
  type        = string
}

variable "manifest_artifact_ids" {
  description = "IDs dos artefatos de manifesto publicados pelo build pipeline."
  type        = map(string)

  validation {
    condition = alltrue([
      contains(keys(var.manifest_artifact_ids), "homol_gru"),
      contains(keys(var.manifest_artifact_ids), "prod_gru"),
    ])
    error_message = "manifest_artifact_ids deve conter homol_gru e prod_gru."
  }
}

# Ao habilitar VCP, inclua também as chaves homol_vcp e prod_vcp neste mapa.

variable "number_of_approvals_required" {
  description = "Quantidade de aprovações necessárias antes do deployment de produção."
  type        = number
  default     = 1

  validation {
    condition     = var.number_of_approvals_required >= 1 && floor(var.number_of_approvals_required) == var.number_of_approvals_required
    error_message = "number_of_approvals_required deve ser um número inteiro maior ou igual a 1."
  }
}
