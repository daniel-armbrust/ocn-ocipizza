# devops/fn-certificate-renewer/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospeda o pipeline da Function."
  type        = string
}

variable "compartment_id" {
  description = "OCID do compartment das Applications, Functions e schedules."
  type        = string
}

variable "repository_id" {
  description = "OCID do repositório espelhado no OCI Code Repository."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do repositório espelhado no OCI Code Repository."
  type        = string
}

variable "repository_branch" {
  description = "Branch consumida pelo Managed Build."
  type        = string
}

variable "private_subnet_id" {
  description = "OCID da subnet privada usada pelo Managed Build runner."
  type        = string
}

variable "container_repository_url" {
  description = "URL do repositório OCIR que receberá a imagem da Function."
  type        = string
}

variable "production_application_id" {
  description = "OCID da Application de produção da Function."
  type        = string
}

variable "staging_application_id" {
  description = "OCID da Application de staging da Function."
  type        = string
}

variable "function_region" {
  description = "Região OCI em que as Applications e Functions serão provisionadas."
  type        = string
}

variable "oci_auth_mode" {
  description = "Modo de autenticação OCI fornecido ao Managed Build."
  type        = string
  default     = "resource_principal"
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo do Managed Build stage, em segundos."
  type        = number
  default     = 1200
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
