#
# devops/ocipizza-pipeline/kubernetes/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospeda o pipeline completo."
  type        = string
}

variable "build_pipeline_id" {
  description = "OCID do Build Pipeline completo que receberá os stages Kubernetes."
  type        = string
}

variable "repository_id" {
  description = "OCID do repositório OCI DevOps que contém os scripts e Build Specs."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do repositório consumido pelos Managed Builds."
  type        = string
}

variable "repository_branch" {
  description = "Branch do repositório usada pelos Managed Builds Kubernetes."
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
  description = "Tempo máximo de execução de cada Managed Build stage."
  type        = number
}

variable "certificate_stage_id" {
  description = "OCID do stage que cria ou renova os certificados antes do render do Ingress."
  type        = string
}

variable "manifest_repository_id" {
  description = "OCID do Artifact Registry que armazena os manifests Kubernetes renderizados."
  type        = string
}

variable "deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline completo da aplicação."
  type        = string
}

variable "oke_gru_deploy_environment_id" {
  description = "OCID do ambiente de deployment do OKE de GRU."
  type        = string
}

variable "service_homol_stage_ids" {
  description = "IDs dos stages de homologação dos serviços da aplicação."
  type        = map(string)
  default     = {}
}

variable "service_prod_stage_ids" {
  description = "IDs dos stages de produção dos serviços da aplicação."
  type        = map(string)
}
