#
# devops/kubernetes-cleanup/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospedará a pipeline de cleanup."
  type        = string
}

variable "repository_id" {
  description = "OCID do Code Repository que contém os scripts de cleanup."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do Code Repository consumido pelo Managed Build."
  type        = string
}

variable "repository_branch" {
  description = "Branch do Code Repository consumida pelo Managed Build."
  type        = string
}

variable "private_subnet_id" {
  description = "OCID da subnet privada usada pelo Managed Build runner."
  type        = string
}

variable "ingress_targets" {
  description = "Configurações dos clusters OKE usados pelo cleanup."
  type = map(object({
    cluster_id             = string
    oci_region             = string
    deployment_environment = string
    region_key             = string
    kubernetes_namespace   = string
    oci_auth_mode          = string
  }))

  validation {
    condition = length(setsubtract(
      toset(keys(var.ingress_targets)),
      toset(["GRU_PROD", "VCP_PROD", "GRU_HOMOL", "VCP_HOMOL"]),
      )) == 0 && length(setsubtract(
      toset(["GRU_PROD", "VCP_PROD", "GRU_HOMOL", "VCP_HOMOL"]),
      toset(keys(var.ingress_targets)),
    )) == 0
    error_message = "ingress_targets deve conter exatamente GRU_PROD, VCP_PROD, GRU_HOMOL e VCP_HOMOL."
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
  default     = 3600
}
