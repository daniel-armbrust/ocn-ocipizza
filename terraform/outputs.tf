#
# outputs.tf
#

output "iam_instances_dynamic_group_id" {
  description = "OCID do dynamic group dos workloads do OCI Pizza."
  value       = oci_identity_dynamic_group.ocipizza_instances.id
}

output "iam_devops_dynamic_group_id" {
  description = "OCID do dynamic group dos resource principals do OCI DevOps."
  value       = oci_identity_dynamic_group.ocipizza_devops.id
}

output "iam_instance_principals_policy_id" {
  description = "OCID da policy dos Instance Principals do OCI Pizza."
  value       = oci_identity_policy.ocipizza_instance_principals.id
}

output "iam_devops_policy_id" {
  description = "OCID da policy das pipelines do OCI DevOps."
  value       = oci_identity_policy.ocipizza_devops.id
}

output "iam_service_principals_policy_id" {
  description = "OCID da policy dos serviços gerenciados."
  value       = oci_identity_policy.ocipizza_service_principals.id
}

output "notifications_topic_id" {
  description = "OCID do Topic de notificações usado pelo OCI DevOps em São Paulo."
  value       = module.notifications_gru.topic_id
}

output "notifications_email_subscription_id" {
  description = "OCID da assinatura de e-mail do Topic do OCI DevOps."
  value       = module.notifications_gru.subscription_id
}

output "vault_id" {
  description = "OCID do Vault persistente do OCI Pizza em São Paulo."
  value       = module.vault_gru.vault_id
}

output "vault_key_id" {
  description = "OCID da chave que criptografa os Secrets do OCI Pizza."
  value       = module.vault_gru.key_id
}

output "github_pat_secret_id" {
  description = "OCID do Secret que contém o PAT do GitHub."
  value       = module.vault_gru.github_pat_secret_id
}

output "ocir_credentials_secret_id" {
  description = "OCID do Secret que contém as credenciais do OCIR."
  value       = module.vault_gru.ocir_credentials_secret_id
}

output "ocir_certificate_renewer_repository_id" {
  description = "OCID do repositório da imagem da Function fn-certificate-renewer."
  value       = module.ocir_gru.certificate_renewer_repository_id
}

output "acme_account_secret_id" {
  description = "OCID do Secret que contém a chave privada da conta ACME de produção."
  value       = module.vault_gru.acme_account_secret_id
}

output "acme_staging_account_secret_id" {
  description = "OCID do Secret que contém a chave privada da conta ACME de staging."
  value       = module.vault_gru.acme_staging_account_secret_id
}

output "ocir_pizza_service_repository_id" {
  description = "OCID do repositório de imagens do pizza-service no OCIR de São Paulo."
  value       = module.ocir_gru.pizza_service_repository_id
}

output "ocir_pizza_service_repository_name" {
  description = "Nome do repositório de imagens do pizza-service no OCIR."
  value       = module.ocir_gru.pizza_service_repository_name
}

output "ocir_pizza_service_repository_namespace" {
  description = "Namespace da tenancy usado pelo repositório do pizza-service no OCIR."
  value       = module.ocir_gru.pizza_service_repository_namespace
}

output "ocir_pizza_service_repository_url" {
  description = "URL completa do repositório do pizza-service no OCIR, sem tag."
  value       = module.ocir_gru.pizza_service_repository_url
}

output "ocir_user_service_repository_id" {
  description = "OCID do repositório de imagens do user-service no OCIR de São Paulo."
  value       = module.ocir_gru.user_service_repository_id
}

output "ocir_user_service_repository_name" {
  description = "Nome do repositório de imagens do user-service no OCIR."
  value       = module.ocir_gru.user_service_repository_name
}

output "ocir_user_service_repository_url" {
  description = "URL completa do repositório do user-service no OCIR, sem tag."
  value       = module.ocir_gru.user_service_repository_url
}

output "ocir_admin_service_repository_id" {
  description = "OCID do repositório de imagens do admin-service no OCIR de São Paulo."
  value       = module.ocir_gru.admin_service_repository_id
}

output "ocir_admin_service_repository_name" {
  description = "Nome do repositório de imagens do admin-service no OCIR."
  value       = module.ocir_gru.admin_service_repository_name
}

output "ocir_admin_service_repository_url" {
  description = "URL completa do repositório do admin-service no OCIR, sem tag."
  value       = module.ocir_gru.admin_service_repository_url
}

output "ocir_chatbot_service_repository_id" {
  description = "OCID do repositório de imagens do chatbot-service no OCIR de São Paulo."
  value       = module.ocir_gru.chatbot_service_repository_id
}

output "ocir_chatbot_service_repository_name" {
  description = "Nome do repositório de imagens do chatbot-service no OCIR."
  value       = module.ocir_gru.chatbot_service_repository_name
}

output "ocir_chatbot_service_repository_url" {
  description = "URL completa do repositório do chatbot-service no OCIR, sem tag."
  value       = module.ocir_gru.chatbot_service_repository_url
}

output "ocir_delivery_service_repository_id" {
  description = "OCID do repositório de imagens do delivery-service no OCIR de São Paulo."
  value       = module.ocir_gru.delivery_service_repository_id
}

output "ocir_delivery_service_repository_name" {
  description = "Nome do repositório de imagens do delivery-service no OCIR."
  value       = module.ocir_gru.delivery_service_repository_name
}

output "ocir_delivery_service_repository_url" {
  description = "URL completa do repositório do delivery-service no OCIR, sem tag."
  value       = module.ocir_gru.delivery_service_repository_url
}

output "ocir_frontend_service_repository_id" {
  description = "OCID do repositório de imagens do frontend-service no OCIR de São Paulo."
  value       = module.ocir_gru.frontend_service_repository_id
}

output "ocir_frontend_service_repository_name" {
  description = "Nome do repositório de imagens do frontend-service no OCIR."
  value       = module.ocir_gru.frontend_service_repository_name
}

output "ocir_frontend_service_repository_url" {
  description = "URL completa do repositório do frontend-service no OCIR, sem tag."
  value       = module.ocir_gru.frontend_service_repository_url
}

output "ocir_notification_service_repository_id" {
  description = "OCID do repositório de imagens do notification-service no OCIR de São Paulo."
  value       = module.ocir_gru.notification_service_repository_id
}

output "ocir_notification_service_repository_name" {
  description = "Nome do repositório de imagens do notification-service no OCIR."
  value       = module.ocir_gru.notification_service_repository_name
}

output "ocir_notification_service_repository_url" {
  description = "URL completa do repositório do notification-service no OCIR, sem tag."
  value       = module.ocir_gru.notification_service_repository_url
}

output "ocir_order_service_repository_id" {
  description = "OCID do repositório de imagens do order-service no OCIR de São Paulo."
  value       = module.ocir_gru.order_service_repository_id
}

output "ocir_order_service_repository_name" {
  description = "Nome do repositório de imagens do order-service no OCIR."
  value       = module.ocir_gru.order_service_repository_name
}

output "ocir_order_service_repository_url" {
  description = "URL completa do repositório do order-service no OCIR, sem tag."
  value       = module.ocir_gru.order_service_repository_url
}

output "devops_project_id" {
  description = "OCID do projeto OCI DevOps do OCI Pizza."
  value       = module.devops_gru.project_id
}

output "devops_github_connection_id" {
  description = "OCID da conexão externa do OCI DevOps com o GitHub."
  value       = module.devops_gru.github_connection_id
}

output "devops_github_repository_url" {
  description = "URL do repositório GitHub espelhado pelo OCI DevOps."
  value       = module.devops_gru.github_repository_url
}

output "devops_mirrored_repository_id" {
  description = "OCID do repositório do OCI DevOps que espelha o GitHub."
  value       = module.devops_gru.mirrored_repository_id
}

output "devops_mirrored_repository_http_url" {
  description = "URL HTTP do mirror hospedado no OCI Code Repository."
  value       = module.devops_gru.mirrored_repository_http_url
}

output "devops_oke_gru_deploy_environment_id" {
  description = "OCID do ambiente OCI DevOps que referencia o cluster OKE de GRU."
  value       = module.devops_gru.oke_gru_deploy_environment_id
}

output "devops_ocipizza_cleanup_pipeline_id" {
  description = "OCID do pipeline OCI DevOps de cleanup do OCI Pizza."
  value       = module.devops_gru.ocipizza_cleanup_pipeline_id
}

output "vcn_firewall_gru_id" {
  description = "OCID da VCN-FIREWALL em São Paulo."
  value       = module.vcn_firewall_gru.vcn_id
}

output "vcn_firewall_vcp_id" {
  description = "OCID da VCN-FIREWALL em Vinhedo."
  value       = module.vcn_firewall_vcp.vcn_id
}

output "vcn_firewall_gru_subnet_ids" {
  description = "Sub-redes da VCN-FIREWALL em São Paulo."
  value       = module.vcn_firewall_gru.subnet_ids
}

output "vcn_firewall_vcp_subnet_ids" {
  description = "Sub-redes da VCN-FIREWALL em Vinhedo."
  value       = module.vcn_firewall_vcp.subnet_ids
}

output "vcn_oke_gru_id" {
  description = "OCID da VCN-OKE em São Paulo."
  value       = module.vcn_oke_gru.vcn_id
}

output "vcn_oke_vcp_id" {
  description = "OCID da VCN-OKE em Vinhedo."
  value       = module.vcn_oke_vcp.vcn_id
}

output "vcn_oke_gru_subnet_ids" {
  description = "Sub-redes da VCN-OKE em São Paulo."
  value       = module.vcn_oke_gru.subnet_ids
}

output "vcn_oke_vcp_subnet_ids" {
  description = "Sub-redes da VCN-OKE em Vinhedo."
  value       = module.vcn_oke_vcp.subnet_ids
}

output "oke_gru_id" {
  description = "OCID do cluster OKE em São Paulo."
  value       = module.oke_gru.cluster_id
}

output "oke_vcp_id" {
  description = "OCID do cluster OKE em Vinhedo."
  value       = module.oke_vcp.cluster_id
}

output "oke_gru_node_pool_id" {
  description = "OCID do node pool OKE em São Paulo."
  value       = module.oke_gru.node_pool_id
}

output "oke_vcp_node_pool_id" {
  description = "OCID do node pool OKE em Vinhedo."
  value       = module.oke_vcp.node_pool_id
}

output "vcn_db_gru_id" {
  description = "OCID da VCN-DB em São Paulo."
  value       = module.vcn_db_gru.vcn_id
}

output "vcn_db_vcp_id" {
  description = "OCID da VCN-DB em Vinhedo."
  value       = module.vcn_db_vcp.vcn_id
}

output "vcn_db_gru_subnet_ids" {
  description = "Sub-rede da VCN-DB em São Paulo."
  value       = module.vcn_db_gru.subnet_ids
}

output "vcn_db_vcp_subnet_ids" {
  description = "Sub-rede da VCN-DB em Vinhedo."
  value       = module.vcn_db_vcp.subnet_ids
}

output "vcn_services_gru_id" {
  description = "OCID da VCN-SERVICES em São Paulo."
  value       = module.vcn_services_gru.vcn_id
}

output "vcn_services_vcp_id" {
  description = "OCID da VCN-SERVICES em Vinhedo."
  value       = module.vcn_services_vcp.vcn_id
}

output "vcn_services_gru_subnet_ids" {
  description = "Sub-redes privada de serviços e pública de Load Balancer da VCN-SERVICES em São Paulo."
  value       = module.vcn_services_gru.subnet_ids
}

output "vcn_services_vcp_subnet_ids" {
  description = "Sub-redes privada de serviços e pública de Load Balancer da VCN-SERVICES em Vinhedo."
  value       = module.vcn_services_vcp.subnet_ids
}

output "oci_cache_gru_id" {
  description = "OCID do cluster OCI Cache primary em São Paulo."
  value       = module.oci_cache_gru.cluster_id
}

output "oci_cache_vcp_id" {
  description = "OCID do cluster OCI Cache secondary em Vinhedo."
  value       = module.oci_cache_vcp.cluster_id
}

output "oci_cache_gru_role" {
  description = "Papel do cluster OCI Cache de São Paulo na replicação cross-region."
  value       = module.oci_cache_gru.cluster_role
}

output "oci_cache_vcp_role" {
  description = "Papel do cluster OCI Cache de Vinhedo na replicação cross-region."
  value       = module.oci_cache_vcp.cluster_role
}

output "logging_gru_log_group_id" {
  description = "OCID do grupo de logs em São Paulo."
  value       = module.logging_gru.log_group_id
}

output "functions_gru_application_id" {
  description = "OCID da Application de produção do OCI Functions em São Paulo."
  value       = module.functions_certificate_renewer_production_gru.application_id
}

output "functions_staging_gru_application_id" {
  description = "OCID da Application da Function de renovação em staging em São Paulo."
  value       = module.functions_certificate_renewer_staging_gru.application_id
}

output "certificate_names_gru" {
  description = "Nomes dos certificados públicos administrados pela Function em São Paulo."
  value       = module.certificates_gru.certificate_names
}

output "functions_gru_invocation_log_id" {
  description = "OCID do Service Log de invocação do OCI Functions em São Paulo."
  value       = module.logging_gru.functions_log_id
}

output "logging_vcp_log_group_id" {
  description = "OCID do grupo de logs em Vinhedo."
  value       = module.logging_vcp.log_group_id
}

output "functions_vcp_application_id" {
  description = "OCID da Application de produção do OCI Functions em Vinhedo."
  value       = module.functions_vcp.application_id
}

output "functions_staging_vcp_application_id" {
  description = "OCID da Application da Function de renovação em staging em Vinhedo."
  value       = module.functions_staging_vcp.application_id
}

output "certificate_names_vcp" {
  description = "Nomes dos certificados públicos administrados pela Function em Vinhedo."
  value       = module.certificates_vcp.certificate_names
}

output "functions_vcp_invocation_log_id" {
  description = "OCID do Service Log de invocação do OCI Functions em Vinhedo."
  value       = module.logging_vcp.functions_log_id
}

output "drg_gru_id" {
  description = "OCID do DRG de São Paulo."
  value       = module.drg_gru.drg_id
}

output "drg_vcp_id" {
  description = "OCID do DRG de Vinhedo."
  value       = module.drg_vcp.drg_id
}

output "remote_peering_gru_id" {
  description = "OCID do RPC de São Paulo."
  value       = oci_core_remote_peering_connection.gru.id
}

output "remote_peering_vcp_id" {
  description = "OCID do RPC de Vinhedo."
  value       = oci_core_remote_peering_connection.vcp.id
}

output "compute_firewall_gru_id" {
  description = "OCID do Compute Firewall em São Paulo."
  value       = module.compute_firewall_1_gru.instance_id
}

output "compute_firewall_vcp_id" {
  description = "OCID do Compute Firewall em Vinhedo."
  value       = module.compute_firewall_1_vcp.instance_id
}

output "compute_firewall_gru_trust_vnic_id" {
  description = "OCID legado da VNIC TRUST em São Paulo."
  value       = module.compute_firewall_1_gru.trust_vnic_id
}

output "compute_firewall_vcp_trust_vnic_id" {
  description = "OCID legado da VNIC TRUST em Vinhedo."
  value       = module.compute_firewall_1_vcp.trust_vnic_id
}

output "notifications_queue_gru_id" {
  description = "OCID da fila em São Paulo."
  value       = module.queue_gru.queue_id
}

output "notifications_queue_vcp_id" {
  description = "OCID da fila em Vinhedo."
  value       = module.queue_vcp.queue_id
}

output "public_ip_load_balancer_homol_gru_id" {
  description = "OCID do endereço público reservado para homologação em GRU."
  value       = module.public_ip_load_balancer_homol_gru.public_ip_id
}

output "public_ip_load_balancer_homol_vcp_id" {
  description = "OCID do endereço público reservado para homologação em VCP."
  value       = module.public_ip_load_balancer_homol_vcp.public_ip_id
}

output "bastion_kube_api_gru_id" {
  description = "OCID do Bastion usado para acessar o OKE de GRU."
  value       = module.bastion_kube_api_gru.bastion_id
}

output "bastion_kube_api_gru_port_forward_session_id" {
  description = "OCID da sessão de port-forward para o Kubernetes API de GRU."
  value       = module.bastion_kube_api_gru.kubernetes_api_port_forward_session_id
}

output "bastion_kube_api_gru_port_forward_ssh_metadata" {
  description = "Metadados SSH da sessão de port-forward do Kubernetes API de GRU."
  value       = module.bastion_kube_api_gru.kubernetes_api_port_forward_ssh_metadata
  sensitive   = true
}
