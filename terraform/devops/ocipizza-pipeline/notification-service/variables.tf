#
# devops/ocipizza-pipeline/notification-service/variables.tf
#

variable "deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline completo da aplicação."
  type        = string
}

variable "oke_gru_deploy_environment_id" {
  description = "OCID do ambiente de deployment do OKE de GRU."
  type        = string
}

variable "manifest_artifact_ids" {
  description = "OCIDs dos manifestos do serviço para homologação e produção em GRU."
  type        = map(string)
}

variable "service_name" {
  description = "Nome do microsserviço implantado pelo módulo."
  type        = string
}

variable "build_pipeline_id" {
  description = "OCID do Build Pipeline completo da aplicação."
  type        = string
}

variable "repository_id" {
  description = "OCID do repositório OCI DevOps usado pelo Build Stage."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do repositório usado pelo Build Stage."
  type        = string
}

variable "repository_branch" {
  description = "Branch usada pelo Build Stage."
  type        = string
}

variable "private_subnet_id" {
  description = "OCID da sub-rede privada usada pelo Managed Build runner."
  type        = string
}

variable "build_runner_image" {
  description = "Imagem usada pelo Managed Build runner."
  type        = string
}

variable "build_runner_ocpus" {
  description = "Quantidade de OCPUs do Managed Build runner."
  type        = number
}

variable "build_runner_memory_in_gbs" {
  description = "Memória em GB do Managed Build runner."
  type        = number
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo de execução do Build Stage, em segundos."
  type        = number
}

variable "image_artifact_id" {
  description = "OCID do artefato de imagem do microsserviço."
  type        = string
}
