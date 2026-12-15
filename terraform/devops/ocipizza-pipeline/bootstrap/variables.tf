#
# devops/ocipizza-pipeline/bootstrap/variables.tf
#

variable "build_pipeline_id" {
  description = "OCID do Build Pipeline completo que receberá os stages de bootstrap."
  type        = string
}

variable "repository_id" {
  description = "OCID do repositório OCI DevOps consumido pelos Managed Builds."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do repositório OCI DevOps consumido pelos Managed Builds."
  type        = string
}

variable "repository_branch" {
  description = "Branch do repositório usada pelos stages de bootstrap."
  type        = string
}

variable "private_subnet_id" {
  description = "OCID da sub-rede privada usada pelos Managed Build runners."
  type        = string
}

variable "build_runner_image" {
  description = "Imagem do sistema operacional usada pelos Managed Build runners."
  type        = string
}

variable "build_runner_ocpus" {
  description = "Quantidade de OCPUs alocada aos Managed Build runners."
  type        = number
}

variable "build_runner_memory_in_gbs" {
  description = "Memória, em GB, alocada aos Managed Build runners."
  type        = number
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo de execução dos stages de bootstrap, em segundos."
  type        = number
}
