# devops/ocipizza-pipeline/fn-certificate-renewer/variables.tf
#

variable "build_pipeline_id" {
  description = "OCID do Build Pipeline completo que receberá o stage da Function."
  type        = string
}

variable "repository_id" {
  description = "OCID do repositório OCI DevOps consumido pelo Managed Build."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do repositório consumido pelo Managed Build."
  type        = string
}

variable "repository_branch" {
  description = "Branch do repositório usada pelo stage da Function."
  type        = string
}

variable "private_subnet_id" {
  description = "OCID da sub-rede privada usada pelo Managed Build runner."
  type        = string
}

variable "build_runner_image" {
  description = "Imagem do sistema operacional usada pelo Managed Build runner."
  type        = string
}

variable "build_runner_ocpus" {
  description = "Quantidade de OCPUs alocada ao Managed Build runner."
  type        = number
}

variable "build_runner_memory_in_gbs" {
  description = "Memória, em GB, alocada ao Managed Build runner."
  type        = number
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo de execução do stage da Function, em segundos."
  type        = number
}
