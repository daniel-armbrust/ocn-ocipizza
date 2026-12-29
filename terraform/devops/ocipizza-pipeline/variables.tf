#
# devops/ocipizza-pipeline/variables.tf
#

variable "project_id" {
  description = "OCID do projeto OCI DevOps que hospedará o pipeline completo."
  type        = string
}

variable "compartment_id" {
  description = "OCID do compartment que contém os recursos usados pelos bootstraps."
  type        = string
}

variable "notification_queue_id_gru" {
  description = "OCID da fila OCI Queue usada pelo notification-service em GRU."
  type        = string
}

variable "objectstorage_namespace" {
  description = "Namespace Object Storage usado para formar as imagens e configurações OCI."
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

variable "oke_gru_deploy_environment_id" {
  description = "OCID do ambiente de deployment que referencia o cluster OKE de GRU."
  type        = string
}

variable "admin_service_log_id_gru" {
  description = "OCID do log customizado usado pelo admin-service em GRU."
  type        = string
}

variable "frontend_service_log_id_gru" {
  description = "OCID do log customizado usado pelo frontend-service em GRU."
  type        = string
}

variable "repository_id" {
  description = "OCID do repositório espelhado no OCI Code Repository."
  type        = string
}

variable "repository_url" {
  description = "URL HTTP do repositório espelhado no OCI Code Repository."
  type        = string
}

variable "repository_branch" {
  description = "Branch usada pelo Build Stage do admin-service."
  type        = string
}

variable "private_subnet_id" {
  description = "OCID da sub-rede privada usada pelo Managed Build runner."
  type        = string
}

variable "stage_execution_timeout_in_seconds" {
  description = "Tempo máximo do Build Stage, em segundos."
  type        = number
  default     = 1200
}

variable "build_runner_image" {
  description = "Imagem do sistema operacional usada pelo Managed Build runner."
  type        = string
  default     = "OL8_X86_64_STANDARD_10"
}

variable "build_runner_ocpus" {
  description = "Quantidade de OCPUs alocada ao Managed Build runner."
  type        = number
  default     = 2
}

variable "build_runner_memory_in_gbs" {
  description = "Memória, em GB, alocada ao Managed Build runner."
  type        = number
  default     = 4
}

variable "admin_service_image_artifact_id" {
  description = "OCID do artefato de imagem do admin-service."
  type        = string
}

variable "admin_service_manifest_artifact_ids" {
  description = "OCIDs dos artefatos de manifesto do admin-service."
  type        = map(string)
}

variable "frontend_service_image_artifact_id" {
  description = "OCID do artefato de imagem do frontend-service."
  type        = string
}

variable "frontend_service_manifest_artifact_ids" {
  description = "OCIDs dos artefatos de manifesto do frontend-service."
  type        = map(string)
}

variable "delivery_service_log_id_gru" {
  description = "OCID do log customizado usado pelo delivery-service em GRU."
  type        = string
}

variable "delivery_service_image_artifact_id" {
  description = "OCID do artefato de imagem do delivery-service."
  type        = string
}

variable "delivery_service_manifest_artifact_ids" {
  description = "OCIDs dos artefatos de manifesto do delivery-service."
  type        = map(string)
}

variable "notification_service_log_id_gru" {
  description = "OCID do log customizado usado pelo notification-service em GRU."
  type        = string
}

variable "notification_service_image_artifact_id" {
  description = "OCID do artefato de imagem do notification-service."
  type        = string
}

variable "notification_service_manifest_artifact_ids" {
  description = "OCIDs dos artefatos de manifesto do notification-service."
  type        = map(string)
}

variable "order_service_log_id_gru" {
  description = "OCID do log customizado usado pelo order-service em GRU."
  type        = string
}

variable "order_service_image_artifact_id" {
  description = "OCID do artefato de imagem do order-service."
  type        = string
}

variable "order_service_manifest_artifact_ids" {
  description = "OCIDs dos artefatos de manifesto do order-service."
  type        = map(string)
}

variable "pizza_service_log_id_gru" {
  description = "OCID do log customizado usado pelo pizza-service em GRU."
  type        = string
}

variable "pizza_service_image_artifact_id" {
  description = "OCID do artefato de imagem do pizza-service."
  type        = string
}

variable "pizza_service_manifest_artifact_ids" {
  description = "OCIDs dos artefatos de manifesto do pizza-service."
  type        = map(string)
}

variable "user_service_log_id_gru" {
  description = "OCID do log customizado usado pelo user-service em GRU."
  type        = string
}

variable "user_service_image_artifact_id" {
  description = "OCID do artefato de imagem do user-service."
  type        = string
}

variable "user_service_manifest_artifact_ids" {
  description = "OCIDs dos artefatos de manifesto do user-service."
  type        = map(string)
}

variable "vault_id" {
  description = "OCID do Vault usado pelos stages de Secrets Kubernetes."
  type        = string
}

variable "oci_auth_mode" {
  description = "Modo de autenticação OCI fornecido externamente ao Build Pipeline."
  type        = string
  default     = "instance_principal"
}

variable "devops_oci_auth_mode" {
  description = "Modo de autenticação OCI usado pelo pipeline para acessar a API do OCI DevOps."
  type        = string
  default     = "resource_principal"
}

variable "certificate_renewer_region" {
  description = "Região da Function que gera e renova os certificados TLS."
  type        = string
}

variable "certificate_renewer_build_pipeline_id" {
  description = "OCID do Build Pipeline que constrói e provisiona a Function de certificados."
  type        = string
}

variable "manifest_repository_id" {
  description = "OCID do Artifact Registry que armazena os manifests Kubernetes renderizados."
  type        = string
}

variable "ingress_targets" {
  description = "Parâmetros dos clusters e do OCI Native Ingress por destino."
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
