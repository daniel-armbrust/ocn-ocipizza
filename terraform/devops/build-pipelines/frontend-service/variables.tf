#
# devops/build-pipelines/frontend-service/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospeda o build pipeline."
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
  description = "OCID da sub-rede privada usada pelo Managed Build runner."
  type        = string
}

variable "container_repository_url" {
  description = "URL do repositório OCIR que receberá a imagem do frontend-service."
  type        = string
}

variable "manifest_repository_id" {
  description = "OCID do repositório Generic do Artifact Registry para os manifestos."
  type        = string
}

variable "oci_auth_mode" {
  description = "Modo de autenticação OCI fornecido externamente ao Managed Build."
  type        = string
  default     = "instance_principal"
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo de execução do Managed Build stage, em segundos."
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
