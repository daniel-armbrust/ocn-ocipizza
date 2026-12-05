#
# devops/kubernetes/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospedará a pipeline Kubernetes."
  type        = string
}

variable "repository_id" {
  description = "OCID do Code Repository que contém os manifests e scripts Kubernetes."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do Code Repository consumido pelos Managed Builds Kubernetes."
  type        = string

  validation {
    condition     = length(trimspace(var.repository_url)) > 0
    error_message = "repository_url não pode ser vazia."
  }
}

variable "repository_branch" {
  description = "Branch do Code Repository consumida pela pipeline Kubernetes."
  type        = string
  default     = "main"

  validation {
    condition     = length(trimspace(var.repository_branch)) > 0
    error_message = "repository_branch não pode ser vazia."
  }
}

variable "private_subnet_id" {
  description = "OCID da subnet privada usada pelos Managed Build runners Kubernetes."
  type        = string
}

variable "ingress_targets" {
  description = "Configurações dos destinos GRU/VCP em homologação e produção."
  type = map(object({
    cluster_id                                           = string
    oci_region                                           = string
    oci_native_ingress_load_balancer_compartment_id      = string
    oci_native_ingress_load_balancer_subnet_id           = string
    oci_native_ingress_reserved_public_address_id        = string
    deployment_environment                               = string
    region_key                                           = string
    kubernetes_namespace                                 = string
    oci_native_ingress_host                              = string
    oci_native_ingress_class_name                        = string
    oci_native_ingress_class_parameters_name             = string
    oci_native_ingress_policy                            = string
    oci_native_ingress_http_listener_port                = string
    oci_native_ingress_listener_connection_idle_timeout  = string
    oci_native_ingress_healthcheck_interval_milliseconds = string
    oci_native_ingress_healthcheck_timeout_milliseconds  = string
    oci_native_ingress_healthcheck_retries               = string
    oci_native_ingress_min_bandwidth_mbps                = string
    oci_native_ingress_max_bandwidth_mbps                = string
    oci_auth_mode                                        = string
    oci_native_ingress_auth_type                         = string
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
  description = "Imagem do sistema operacional usada pelos Managed Build runners."
  type        = string
  default     = "OL8_X86_64_STANDARD_10"

  validation {
    condition = contains([
      "OL7_X86_64_STANDARD_10",
      "OL8_X86_64_STANDARD_10",
    ], var.build_runner_image)

    error_message = "build_runner_image deve ser OL7_X86_64_STANDARD_10 ou OL8_X86_64_STANDARD_10."
  }
}

variable "build_runner_ocpus" {
  description = "Quantidade de OCPUs alocada aos Managed Build runners."
  type        = number
  default     = 2

  validation {
    condition     = var.build_runner_ocpus > 0 && floor(var.build_runner_ocpus) == var.build_runner_ocpus
    error_message = "build_runner_ocpus deve ser um número inteiro maior que zero."
  }
}

variable "build_runner_memory_in_gbs" {
  description = "Memória, em GB, alocada aos Managed Build runners."
  type        = number
  default     = 4

  validation {
    condition     = var.build_runner_memory_in_gbs > 0
    error_message = "build_runner_memory_in_gbs deve ser maior que zero."
  }
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo de execução dos Managed Build stages, em segundos."
  type        = number
  default     = 1200

  validation {
    condition     = var.stage_execution_timeout_in_seconds > 0 && floor(var.stage_execution_timeout_in_seconds) == var.stage_execution_timeout_in_seconds
    error_message = "stage_execution_timeout_in_seconds deve ser um número inteiro maior que zero."
  }
}
