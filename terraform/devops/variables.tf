#
# devops/variables.tf
#

variable "compartment_id" {
  type = string
}

variable "notification_topic_id" {
  type = string
}

variable "github_pat_secret_id" {
  type = string
}

variable "private_subnet_id" {
  type = string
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

variable "admin_service_log_id_gru" {
  type = string
}

variable "frontend_service_log_id_gru" {
  type = string
}

variable "frontend_service_container_repository_url" {
  description = "URL do repositório OCIR que receberá a imagem do frontend-service."
  type        = string
}

variable "vault_id" {
  description = "OCID do Vault que contém os Secrets consumidos pelos workloads Kubernetes."
  type        = string
}

variable "redis_host" {
  description = "Nome DNS privado usado pelos scripts para montar os Secrets Redis."
  type        = string
  default     = "redis.ocipizza.internal"
}

variable "oci_auth_mode" {
  description = "Modo de autenticação OCI fornecido externamente aos pipelines."
  type        = string
  default     = "instance_principal"
}

variable "kubernetes_ingress_targets" {
  description = "Parâmetros regionais usados pelos stages de namespaces e OCI Native Ingress."
  type = map(object({
    cluster_id                                           = string
    oci_native_ingress_load_balancer_compartment_id      = string
    oci_native_ingress_load_balancer_subnet_id           = string
    oci_native_ingress_reserved_public_address_id        = string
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
}

variable "stage_execution_timeout_in_seconds" {
  type    = number
  default = 1200
}
