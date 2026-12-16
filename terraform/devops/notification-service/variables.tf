#
# devops/notification-service/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps."
  type        = string
}

variable "repository_id" {
  description = "OCID do repositório espelhado."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do repositório espelhado."
  type        = string
}

variable "repository_branch" {
  description = "Branch consumida pelo Managed Build."
  type        = string
}

variable "private_subnet_id" {
  description = "OCID da sub-rede privada do Managed Build."
  type        = string
}

variable "container_repository_url" {
  description = "URL do repositório OCIR do notification-service."
  type        = string
}

variable "manifest_repository_id" {
  description = "OCID do Artifact Registry dos manifestos."
  type        = string
}

variable "oci_auth_mode" {
  description = "Modo de autenticação OCI fornecido ao Managed Build."
  type        = string
  default     = "instance_principal"
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo de execução do Managed Build stage, em segundos."
  type        = number
  default     = 1200
}

variable "build_runner_image" {
  description = "Imagem do Managed Build runner."
  type        = string
  default     = "OL8_X86_64_STANDARD_10"
}

variable "build_runner_ocpus" {
  description = "OCPUs do Managed Build runner."
  type        = number
  default     = 2
}

variable "build_runner_memory_in_gbs" {
  description = "Memória do Managed Build runner, em GB."
  type        = number
  default     = 4
}

variable "oke_gru_deploy_environment_id" {
  description = "Ambiente OCI DevOps do OKE de GRU."
  type        = string
}

variable "notification_service_log_id_gru" {
  description = "OCID do log do notification-service em GRU."
  type        = string
}

variable "compartment_id" {
  description = "OCID do compartment que contém os recursos OCI usados pelo notification-service."
  type        = string
}

variable "notification_queue_id_gru" {
  description = "OCID da fila OCI Queue usada pelo notification-service em GRU."
  type        = string
}

variable "number_of_approvals_required" {
  description = "Quantidade de aprovações para produção."
  type        = number
  default     = 1
  validation {
    condition     = var.number_of_approvals_required >= 1 && floor(var.number_of_approvals_required) == var.number_of_approvals_required
    error_message = "number_of_approvals_required deve ser inteiro e maior ou igual a 1."
  }
}
