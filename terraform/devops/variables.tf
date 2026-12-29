#
# devops/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que contém os recursos da aplicação."
  type        = string
}

variable "mysql_primary_db_system_id" {
  description = "OCID do DB System MySQL primário usado pelo bootstrap."
  type        = string
}

variable "mysql_secondary_db_system_id" {
  description = "OCID do DB System MySQL secundário usado pelo bootstrap."
  type        = string
}

variable "mysql_primary_host" {
  description = "Endereço privado do endpoint MySQL primário usado pelo canal de replicação."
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

variable "user_service_jwt_private_key_secret_id_gru" {
  description = "OCID do Secret Vault com a chave privada JWT usada pelo user-service em GRU."
  type        = string
}

variable "notification_topic_id" {
  type = string
}

variable "notification_queue_id_gru" {
  description = "OCID da fila OCI Queue usada pelo notification-service em GRU."
  type        = string
}

variable "github_pat_secret_id" {
  type = string
}

variable "private_subnet_id" {
  type = string
}

variable "certificate_renewer_production_application_id" {
  description = "OCID da Application de produção da Function de renovação de certificados."
  type        = string
}

variable "certificate_renewer_staging_application_id" {
  description = "OCID da Application de staging da Function de renovação de certificados."
  type        = string
}

variable "certificate_renewer_region" {
  description = "Região OCI usada pelas Applications da Function de renovação de certificados."
  type        = string
}

variable "objectstorage_namespace" {
  type = string
}

variable "manifest_repository_id" {
  type = string
}

variable "oke_gru_cluster_id" {
  type = string
}

variable "oke_gru_deploy_environment_subnet_id" {
  type = string
}

variable "oke_vcp_cluster_id" {
  type = string
}

variable "oke_vcp_deploy_environment_subnet_id" {
  type = string
}

variable "admin_service_log_id_gru" {
  type = string
}

variable "frontend_service_log_id_gru" {
  type = string
}

variable "chatbot_service_log_id_gru" {
  description = "OCID do log customizado usado pelo chatbot-service em GRU."
  type        = string
}

variable "delivery_service_log_id_gru" {
  description = "OCID do log customizado usado pelo delivery-service em GRU."
  type        = string
}

variable "notification_service_log_id_gru" {
  description = "OCID do log customizado usado pelo notification-service em GRU."
  type        = string
}

variable "order_service_log_id_gru" {
  description = "OCID do log customizado usado pelo order-service em GRU."
  type        = string
}

variable "pizza_service_log_id_gru" {
  description = "OCID do log customizado usado pelo pizza-service em GRU."
  type        = string
}

variable "user_service_log_id_gru" {
  description = "OCID do log customizado usado pelo user-service em GRU."
  type        = string
}

variable "frontend_service_container_repository_url" {
  description = "URL do repositório OCIR que receberá a imagem do frontend-service."
  type        = string
}

variable "vault_id" {
  description = "OCID do Vault que contém os Secrets consumidos pelos workloads Kubernetes."
  type        = string
}

variable "oci_auth_mode" {
  description = "Modo de autenticação OCI fornecido externamente aos pipelines."
  type        = string
  default     = "instance_principal"
}

variable "devops_oci_auth_mode" {
  description = "Modo de autenticação OCI usado pelo pipeline para acessar a API do OCI DevOps."
  type        = string
  default     = "resource_principal"
}

variable "kubernetes_ingress_targets" {
  description = "Parâmetros regionais usados pelos stages de namespaces e OCI Native Ingress."
  type = map(object({
    cluster_id                                           = string
    oci_native_ingress_load_balancer_compartment_id      = string
    oci_native_ingress_load_balancer_subnet_id           = string
    oci_native_ingress_reserved_public_address_id        = string
    oci_native_ingress_policy                            = string
    oci_native_ingress_waf_policy_ocid                   = string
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
}

variable "stage_execution_timeout_in_seconds" {
  type    = number
  default = 1200
}
