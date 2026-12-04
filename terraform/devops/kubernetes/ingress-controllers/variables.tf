# devops/kubernetes/ingress-controllers/variables.tf

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospedará a pipeline."
  type        = string
}

variable "repository_id" {
  description = "OCID do Code Repository que contém os manifests e o script do controlador."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do Code Repository consumido pelo Managed Build."
  type        = string
}

variable "repository_branch" {
  description = "Branch consumida pelo Managed Build."
  type        = string
}

variable "private_subnet_id" {
  description = "OCID da subnet privada usada pelo Managed Build."
  type        = string
}

variable "ingress_targets" {
  description = "Configurações parametrizadas dos destinos GRU/VCP em homologação e produção."
  type = map(object({
    cluster_id                        = string
    oci_region                        = string
    load_balancer_compartment_id      = string
    load_balancer_subnet_id           = string
    reserved_public_address_id        = string
    deployment_environment            = string
    region_key                        = string
    kubernetes_namespace              = string
    ingress_host                      = string
    ingress_class_name                = string
    ingress_class_parameters_name     = string
    ingress_policy                    = string
    http_listener_port                = string
    listener_connection_idle_timeout  = string
    healthcheck_interval_milliseconds = string
    healthcheck_timeout_milliseconds  = string
    healthcheck_retries               = string
    min_bandwidth_mbps                = string
    max_bandwidth_mbps                = string
    oci_auth_mode                     = string
    controller_auth_type              = string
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
}

variable "build_runner_ocpus" {
  description = "Quantidade de OCPUs do Managed Build runner."
  type        = number
}

variable "build_runner_memory_in_gbs" {
  description = "Memória, em GB, do Managed Build runner."
  type        = number
}

variable "stage_execution_timeout_in_seconds" {
  description = "Timeout do stage de instalação do controlador."
  type        = number
  default     = 1800
}
