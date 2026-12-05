#
# devops/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que hospedará os recursos do OCI DevOps."
  type        = string
}

variable "notification_topic_id" {
  description = "OCID do Topic usado pelas notificações do projeto OCI DevOps."
  type        = string
}

variable "github_pat_secret_id" {
  description = "OCID do Secret no OCI Vault que contém o PAT do GitHub."
  type        = string
}

variable "private_subnet_id" {
  description = "OCID da subnet privada usada pelos Managed Build stages do OCI DevOps."
  type        = string
}

variable "oke_gru_cluster_id" {
  description = "OCID do cluster OKE de GRU usado pelos Deployment Pipelines."
  type        = string
}

variable "oke_vcp_cluster_id" {
  description = "OCID do cluster OKE de VCP usado pelos Deployment Pipelines."
  type        = string
}

variable "oke_gru_deploy_environment_subnet_id" {
  description = "Subnet privada usada pelo ambiente de deployment do OKE de GRU."
  type        = string
}

variable "oke_vcp_deploy_environment_subnet_id" {
  description = "Subnet privada usada pelo ambiente de deployment do OKE de VCP."
  type        = string
}

variable "deploy_environment_network_channel_type" {
  description = "Tipo do canal de rede dos ambientes OKE privados."
  type        = string
  default     = "PRIVATE_ENDPOINT_CHANNEL"

  validation {
    condition = contains([
      "PRIVATE_ENDPOINT_CHANNEL",
      "SERVICE_VNIC_CHANNEL",
    ], var.deploy_environment_network_channel_type)
    error_message = "deploy_environment_network_channel_type deve ser PRIVATE_ENDPOINT_CHANNEL ou SERVICE_VNIC_CHANNEL."
  }
}

variable "objectstorage_namespace" {
  description = "Namespace do Object Storage da tenancy usado para compor URLs do OCIR."
  type        = string

  validation {
    condition     = length(trimspace(var.objectstorage_namespace)) > 0
    error_message = "objectstorage_namespace não pode ser vazio."
  }
}

variable "manifest_repository_id" {
  description = "OCID do repositório Generic do Artifact Registry de GRU para os manifestos Kubernetes."
  type        = string
}

variable "mysql_primary_region" {
  description = "Região do MySQL primary usada pela pipeline de bootstrap."
  type        = string
  default     = "sa-saopaulo-1"
}

variable "mysql_secondary_region" {
  description = "Região do MySQL secondary usada pela pipeline de bootstrap."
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
  description = "OCID do Secret com as credenciais de replicação do MySQL."
  type        = string
}

variable "user_service_database_credentials_secret_id" {
  description = "OCID do Secret com as credenciais de banco do user-service."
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
