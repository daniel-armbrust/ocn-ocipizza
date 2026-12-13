#
# devops/ocipizza-cleanup-pipeline/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospedará o pipeline de cleanup."
  type        = string
}

variable "repository_id" {
  description = "OCID do repositório espelhado que contém os scripts de cleanup."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do repositório espelhado consumido pelo Managed Build."
  type        = string
}

variable "repository_branch" {
  description = "Branch do repositório usada pelo Managed Build de cleanup."
  type        = string
}

variable "private_subnet_id" {
  description = "OCID da sub-rede privada usada pelo Managed Build runner."
  type        = string
}

variable "cleanup_targets" {
  description = "Clusters OKE e modo de autenticação usados pelo cleanup regional."
  type = map(object({
    cluster_id    = string
    oci_auth_mode = string
  }))

  validation {
    condition = length(setsubtract(
      toset(keys(var.cleanup_targets)),
      toset(["GRU_PROD", "VCP_PROD", "GRU_HOMOL", "VCP_HOMOL"]),
      )) == 0 && length(setsubtract(
      toset(["GRU_PROD", "VCP_PROD", "GRU_HOMOL", "VCP_HOMOL"]),
      toset(keys(var.cleanup_targets)),
    )) == 0
    error_message = "cleanup_targets deve conter GRU_PROD, VCP_PROD, GRU_HOMOL e VCP_HOMOL."
  }
}

variable "build_runner_image" {
  description = "Imagem do sistema operacional usada pelo Managed Build runner."
  type        = string
  default     = "OL8_X86_64_STANDARD_10"
}

variable "build_runner_ocpus" {
  description = "Quantidade de OCPUs alocada ao Managed Build runner."
  type        = number
  default     = 2
}

variable "build_runner_memory_in_gbs" {
  description = "Memória, em GB, alocada ao Managed Build runner."
  type        = number
  default     = 4
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo de execução do Managed Build stage, em segundos."
  type        = number
  default     = 1200
}
