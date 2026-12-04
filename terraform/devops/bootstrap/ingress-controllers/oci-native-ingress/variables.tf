# devops/bootstrap/ingress-controllers/oci-native-ingress/variables.tf

variable "build_pipeline_id" {
  description = "OCID da Build Pipeline compartilhada de bootstrap."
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

variable "oke_cluster_id" {
  description = "OCID do cluster OKE alvo da execução."
  type        = string
}

variable "oci_region" {
  description = "Região do cluster OKE alvo."
  type        = string
}

variable "load_balancer_compartment_id" {
  description = "OCID do compartment onde o Load Balancer será criado."
  type        = string
}

variable "load_balancer_subnet_id" {
  description = "OCID da subnet dos Load Balancers do cluster alvo."
  type        = string
}

variable "reserved_public_address_id" {
  description = "OCID do endereço público reservado para o Load Balancer."
  type        = string
}

variable "deployment_environment" {
  description = "Ambiente do overlay Kustomize."
  type        = string

  validation {
    condition     = contains(["homol", "prod"], var.deployment_environment)
    error_message = "deployment_environment deve ser homol ou prod."
  }
}

variable "region_key" {
  description = "Chave da região usada pelo overlay Kustomize."
  type        = string

  validation {
    condition     = contains(["gru", "vcp"], var.region_key)
    error_message = "region_key deve ser gru ou vcp."
  }
}

variable "kubernetes_namespace" {
  description = "Namespace Kubernetes do ambiente alvo."
  type        = string
}

variable "ingress_host" {
  description = "Hostname público usado pelo Ingress."
  type        = string
}

variable "ingress_class_name" {
  description = "Nome da IngressClass do ambiente alvo."
  type        = string
}

variable "ingress_class_parameters_name" {
  description = "Nome do IngressClassParameters do ambiente alvo."
  type        = string
}

variable "ingress_policy" {
  description = "Política de balanceamento do Load Balancer."
  type        = string
  default     = "LEAST_CONNECTIONS"
}

variable "http_listener_port" {
  description = "Porta HTTP do listener do Load Balancer."
  type        = string
  default     = "80"
}

variable "listener_connection_idle_timeout" {
  description = "Tempo de inatividade da conexão do listener, em segundos."
  type        = string
  default     = "60"
}

variable "healthcheck_interval_milliseconds" {
  description = "Intervalo do health check, em milissegundos."
  type        = string
  default     = "10000"
}

variable "healthcheck_timeout_milliseconds" {
  description = "Timeout do health check, em milissegundos."
  type        = string
  default     = "3000"
}

variable "healthcheck_retries" {
  description = "Quantidade de tentativas do health check."
  type        = string
  default     = "3"
}

variable "min_bandwidth_mbps" {
  description = "Largura de banda mínima do Load Balancer, em Mbps."
  type        = string
  default     = "10"
}

variable "max_bandwidth_mbps" {
  description = "Largura de banda máxima do Load Balancer, em Mbps."
  type        = string
  default     = "100"
}

variable "oci_auth_mode" {
  description = "Modo de autenticação OCI usado pelo script standalone."
  type        = string
  default     = "resource_principal"
}

variable "controller_auth_type" {
  description = "Tipo de autenticação configurado no chart do controlador."
  type        = string
  default     = "instance"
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
