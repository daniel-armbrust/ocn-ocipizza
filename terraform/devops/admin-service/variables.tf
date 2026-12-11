#
# devops/admin-service/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospedará a build pipeline do admin-service."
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

variable "manifest_repository_id" {
  description = "OCID do repositório Generic do Artifact Registry que armazenará os manifestos Kubernetes."
  type        = string
}

variable "admin_service_log_id_gru" {
  description = "OCID do log customizado do admin-service em GRU."
  type        = string
}

variable "admin_service_log_id_vcp" {
  description = "OCID do log customizado do admin-service em VCP."
  type        = string
}

variable "repository_id" {
  description = "OCID do Code Repository espelhado que contém o código do admin-service."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do Code Repository espelhado que contém o código do admin-service."
  type        = string

  validation {
    condition     = length(trimspace(var.repository_url)) > 0
    error_message = "repository_url não pode ser vazia."
  }
}

variable "repository_branch" {
  description = "Branch do Code Repository consumida pela build pipeline do admin-service."
  type        = string
  default     = "main"

  validation {
    condition     = length(trimspace(var.repository_branch)) > 0
    error_message = "repository_branch não pode ser vazia."
  }
}

variable "private_subnet_id" {
  description = "OCID da subnet privada usada pelo Managed Build runner do admin-service."
  type        = string
}

variable "container_repository_url" {
  description = "URL completa do repositório OCIR usado para publicar as imagens do admin-service."
  type        = string

  validation {
    condition     = length(trimspace(var.container_repository_url)) > 0
    error_message = "container_repository_url não pode ser vazia."
  }
}

variable "build_runner_image" {
  description = "Imagem do sistema operacional usada pelo Managed Build runner."
  type        = string
  default     = "OL8_X86_64_STANDARD_10"

  validation {
    condition = contains([
      "OL7_X86_64_STANDARD_10",
      "OL8_X86_64_STANDARD_10",
    ], var.build_runner_image)
    error_message = "build_runner_image deve ser OL7_X86_64_STANDARD_10 ou OL8_X86_64_STANDARD_10."
  }
}

variable "build_runner_ocpus" {
  description = "Quantidade de OCPUs alocada ao Managed Build runner."
  type        = number
  default     = 2

  validation {
    condition     = var.build_runner_ocpus > 0 && floor(var.build_runner_ocpus) == var.build_runner_ocpus
    error_message = "build_runner_ocpus deve ser um número inteiro maior que zero."
  }
}

variable "build_runner_memory_in_gbs" {
  description = "Memória, em GB, alocada ao Managed Build runner."
  type        = number
  default     = 4

  validation {
    condition     = var.build_runner_memory_in_gbs > 0
    error_message = "build_runner_memory_in_gbs deve ser maior que zero."
  }
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo de execução do Managed Build stage, em segundos."
  type        = number
  default     = 1200

  validation {
    condition     = var.stage_execution_timeout_in_seconds > 0 && floor(var.stage_execution_timeout_in_seconds) == var.stage_execution_timeout_in_seconds
    error_message = "stage_execution_timeout_in_seconds deve ser um número inteiro maior que zero."
  }
}
