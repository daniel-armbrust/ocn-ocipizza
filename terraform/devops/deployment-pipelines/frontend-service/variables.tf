#
# devops/deployment-pipelines/frontend-service/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospeda os pipelines do frontend-service."
  type        = string
}

variable "oke_gru_deploy_environment_id" {
  description = "OCID do ambiente OCI DevOps que referencia o cluster OKE de GRU."
  type        = string
}

variable "frontend_service_log_id_gru" {
  description = "OCID do log customizado usado pelo frontend-service em GRU."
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

variable "number_of_approvals_required" {
  description = "Quantidade de aprovações necessárias antes do deployment de produção."
  type        = number
  default     = 1

  validation {
    condition     = var.number_of_approvals_required >= 1 && floor(var.number_of_approvals_required) == var.number_of_approvals_required
    error_message = "number_of_approvals_required deve ser um número inteiro maior ou igual a 1."
  }
}
