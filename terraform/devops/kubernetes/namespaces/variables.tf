#
# devops/kubernetes/namespaces/variables.tf
#

variable "build_pipeline_id" {
  description = "OCID da Build Pipeline Kubernetes que hospeda o stage."
  type        = string
}

variable "repository_id" {
  description = "OCID do Code Repository que contém o Build Spec de namespaces."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do Code Repository consumido pelo Managed Build."
  type        = string

  validation {
    condition     = length(trimspace(var.repository_url)) > 0
    error_message = "repository_url não pode ser vazia."
  }
}

variable "repository_branch" {
  description = "Branch do Code Repository consumida pelo Managed Build."
  type        = string

  validation {
    condition     = length(trimspace(var.repository_branch)) > 0
    error_message = "repository_branch não pode ser vazia."
  }
}

variable "private_subnet_id" {
  description = "OCID da subnet privada usada pelo Managed Build runner."
  type        = string
}

variable "build_runner_image" {
  description = "Imagem do sistema operacional usada pelo Managed Build runner."
  type        = string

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

  validation {
    condition     = var.build_runner_ocpus > 0 && floor(var.build_runner_ocpus) == var.build_runner_ocpus
    error_message = "build_runner_ocpus deve ser um número inteiro maior que zero."
  }
}

variable "build_runner_memory_in_gbs" {
  description = "Memória, em GB, alocada ao Managed Build runner."
  type        = number

  validation {
    condition     = var.build_runner_memory_in_gbs > 0
    error_message = "build_runner_memory_in_gbs deve ser maior que zero."
  }
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo de execução do Managed Build stage, em segundos."
  type        = number

  validation {
    condition     = var.stage_execution_timeout_in_seconds > 0 && floor(var.stage_execution_timeout_in_seconds) == var.stage_execution_timeout_in_seconds
    error_message = "stage_execution_timeout_in_seconds deve ser um número inteiro maior que zero."
  }
}
