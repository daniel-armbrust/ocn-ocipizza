#
# devops/bootstrap/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que contém os recursos usados pelos bootstraps."
  type        = string
}

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospedará as pipelines de bootstrap."
  type        = string
}

variable "repository_id" {
  description = "OCID do Code Repository espelhado que contém os scripts de bootstrap."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do Code Repository espelhado que contém os scripts de bootstrap."
  type        = string

  validation {
    condition     = length(trimspace(var.repository_url)) > 0
    error_message = "repository_url não pode ser vazia."
  }
}

variable "repository_branch" {
  description = "Branch do Code Repository consumida pelos Managed Build stages."
  type        = string
  default     = "main"

  validation {
    condition     = length(trimspace(var.repository_branch)) > 0
    error_message = "repository_branch não pode ser vazia."
  }
}

variable "private_subnet_id" {
  description = "OCID da subnet privada usada pelos Managed Build stages de bootstrap."
  type        = string
}

variable "mysql_primary_region" {
  description = "Região do MySQL primary usada como padrão pela Build Pipeline."
  type        = string
  default     = "sa-saopaulo-1"
}

variable "mysql_secondary_region" {
  description = "Região do MySQL secondary usada como padrão pela Build Pipeline."
  type        = string
  default     = "sa-vinhedo-1"
}

variable "mysql_primary_host" {
  description = "Nome DNS privado usado para acessar o MySQL primary."
  type        = string
  default     = "mysql-write.ocipizza.internal"

  validation {
    condition     = length(trimspace(var.mysql_primary_host)) > 0
    error_message = "mysql_primary_host não pode ser vazio."
  }
}

variable "mysql_primary_db_system_id" {
  description = "OCID do MySQL DB System primary."
  type        = string
}

variable "mysql_secondary_db_system_id" {
  description = "OCID do MySQL DB System secondary."
  type        = string
}

variable "mysql_admin_credentials_secret_id" {
  description = "OCID do Secret com as credenciais administrativas do MySQL."
  type        = string
}

variable "mysql_replication_credentials_secret_id" {
  description = "OCID do Secret com as credenciais do usuário de replicação."
  type        = string
}

variable "user_service_database_credentials_secret_id" {
  description = "OCID do Secret com as credenciais de banco do user-service."
  type        = string
}

variable "ingress_oke_cluster_id" {
  description = "OCID do cluster OKE alvo da instalação inicial do Ingress."
  type        = string
}

variable "ingress_oci_region" {
  description = "Região do cluster OKE alvo do Ingress."
  type        = string
  default     = "sa-saopaulo-1"
}

variable "ingress_load_balancer_compartment_id" {
  description = "OCID do compartment dos Load Balancers do Ingress."
  type        = string
}

variable "ingress_load_balancer_subnet_id" {
  description = "OCID da subnet dos Load Balancers do Ingress."
  type        = string
}

variable "ingress_reserved_public_address_id" {
  description = "OCID do endereço público reservado do Ingress."
  type        = string
}

variable "ingress_deployment_environment" {
  description = "Ambiente inicial do overlay do Ingress."
  type        = string
  default     = "prod"
}

variable "ingress_region_key" {
  description = "Chave regional inicial do overlay do Ingress."
  type        = string
  default     = "gru"
}

variable "ingress_kubernetes_namespace" {
  description = "Namespace inicial do overlay do Ingress."
  type        = string
  default     = "ocipizza-prod"
}

variable "ingress_host" {
  description = "Hostname inicial do Ingress."
  type        = string
  default     = "www.ocipizza.com.br"
}

variable "ingress_class_name" {
  description = "Nome inicial da IngressClass."
  type        = string
  default     = "ocipizza-native-ingress-prod"
}

variable "ingress_class_parameters_name" {
  description = "Nome inicial do IngressClassParameters."
  type        = string
  default     = "ocipizza-ingress-parameters-prod"
}

variable "ingress_policy" {
  description = "Política inicial do Load Balancer do Ingress."
  type        = string
  default     = "LEAST_CONNECTIONS"
}

variable "ingress_http_listener_port" {
  description = "Porta inicial do listener HTTP."
  type        = string
  default     = "80"
}

variable "ingress_listener_connection_idle_timeout" {
  description = "Timeout inicial de inatividade do listener."
  type        = string
  default     = "60"
}

variable "ingress_healthcheck_interval_milliseconds" {
  description = "Intervalo inicial do health check."
  type        = string
  default     = "10000"
}

variable "ingress_healthcheck_timeout_milliseconds" {
  description = "Timeout inicial do health check."
  type        = string
  default     = "3000"
}

variable "ingress_healthcheck_retries" {
  description = "Tentativas iniciais do health check."
  type        = string
  default     = "3"
}

variable "ingress_min_bandwidth_mbps" {
  description = "Largura de banda mínima inicial do Load Balancer."
  type        = string
  default     = "10"
}

variable "ingress_max_bandwidth_mbps" {
  description = "Largura de banda máxima inicial do Load Balancer."
  type        = string
  default     = "100"
}

variable "ingress_oci_auth_mode" {
  description = "Modo de autenticação OCI do instalador standalone."
  type        = string
  default     = "resource_principal"
}

variable "ingress_controller_auth_type" {
  description = "Tipo de autenticação do chart do controlador."
  type        = string
  default     = "instance"
}
