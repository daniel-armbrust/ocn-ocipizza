#
# devops/outputs.tf
#

output "project_id" {
  value = oci_devops_project.ocipizza.id
}

output "github_connection_id" {
  value = oci_devops_connection.github_ocipizza.id
}

output "github_repository_url" {
  value = local.github_repository_url
}

output "mirrored_repository_id" {
  value = oci_devops_repository.ocipizza.id
}

output "mirrored_repository_http_url" {
  value = oci_devops_repository.ocipizza.http_url
}

output "oke_gru_deploy_environment_id" {
  value = oci_devops_deploy_environment.oke_gru.id
}

output "oke_vcp_deploy_environment_id" {
  value = oci_devops_deploy_environment.oke_vcp.id
}

output "admin_service_build_pipeline_id" {
  value = module.admin_service_pipeline.build_pipeline_id
}

output "fn_certificate_renewer_build_pipeline_id" {
  description = "OCID do Build Pipeline da Function fn-certificate-renewer."
  value       = module.fn_certificate_renewer_pipeline.build_pipeline_id
}

output "fn_certificate_renewer_provision_stage_id" {
  description = "OCID do estágio que provisiona as Functions fn-certificate-renewer."
  value       = module.fn_certificate_renewer_pipeline.function_provision_stage_id
}

/* output "admin_service_homol_deploy_pipeline_id" {
  value = module.admin_service_pipeline.homol_deploy_pipeline_id
}
*/

output "admin_service_prod_deploy_pipeline_id" {
  value = module.admin_service_pipeline.prod_deploy_pipeline_id
}

output "frontend_service_build_pipeline_id" {
  description = "OCID do Build Pipeline do frontend-service."
  value       = module.frontend_service_pipeline.build_pipeline_id
}

/* output "frontend_service_homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do frontend-service."
  value       = module.frontend_service_pipeline.homol_deploy_pipeline_id
}
*/

output "frontend_service_prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do frontend-service."
  value       = module.frontend_service_pipeline.prod_deploy_pipeline_id
}

/* output "chatbot_service_homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do chatbot-service."
  value       = module.chatbot_service_pipeline.homol_deploy_pipeline_id
}
*/

output "chatbot_service_prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do chatbot-service."
  value       = module.chatbot_service_pipeline.prod_deploy_pipeline_id
}

/* output "delivery_service_homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do delivery-service."
  value       = module.delivery_service_pipeline.homol_deploy_pipeline_id
}
*/

output "delivery_service_prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do delivery-service."
  value       = module.delivery_service_pipeline.prod_deploy_pipeline_id
}

/* output "notification_service_homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do notification-service."
  value       = module.notification_service_pipeline.homol_deploy_pipeline_id
}
*/

output "notification_service_prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do notification-service."
  value       = module.notification_service_pipeline.prod_deploy_pipeline_id
}

output "delivery_service_build_pipeline_id" {
  description = "OCID do Build Pipeline do delivery-service."
  value       = module.delivery_service_pipeline.build_pipeline_id
}

output "chatbot_service_build_pipeline_id" {
  description = "OCID do Build Pipeline do chatbot-service."
  value       = module.chatbot_service_pipeline.build_pipeline_id
}

output "notification_service_build_pipeline_id" {
  description = "OCID do Build Pipeline do notification-service."
  value       = module.notification_service_pipeline.build_pipeline_id
}

output "order_service_build_pipeline_id" {
  description = "OCID do Build Pipeline do order-service."
  value       = module.order_service_pipeline.build_pipeline_id
}

output "pizza_service_build_pipeline_id" {
  description = "OCID do Build Pipeline do pizza-service."
  value       = module.pizza_service_pipeline.build_pipeline_id
}

output "user_service_build_pipeline_id" {
  description = "OCID do Build Pipeline do user-service."
  value       = module.user_service_pipeline.build_pipeline_id
}

/* output "order_service_homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do order-service."
  value       = module.order_service_pipeline.homol_deploy_pipeline_id
}
*/

output "order_service_prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do order-service."
  value       = module.order_service_pipeline.prod_deploy_pipeline_id
}

/* output "pizza_service_homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do pizza-service."
  value       = module.pizza_service_pipeline.homol_deploy_pipeline_id
}
*/

output "pizza_service_prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do pizza-service."
  value       = module.pizza_service_pipeline.prod_deploy_pipeline_id
}

/* output "user_service_homol_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de homologação do user-service."
  value       = module.user_service_pipeline.homol_deploy_pipeline_id
}
*/

output "user_service_prod_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline de produção do user-service."
  value       = module.user_service_pipeline.prod_deploy_pipeline_id
}

output "ocipizza_pipeline_id" {
  description = "OCID do pipeline orquestrador da aplicação OCI Pizza."
  value       = module.ocipizza_pipeline.build_pipeline_id
}

output "ocipizza_deploy_pipeline_id" {
  description = "OCID do Deployment Pipeline completo da aplicação OCI Pizza."
  value       = module.ocipizza_pipeline.deploy_pipeline_id
}

output "ocipizza_cleanup_pipeline_id" {
  description = "OCID do pipeline de cleanup do OCI Pizza."
  value       = module.ocipizza_cleanup_pipeline.build_pipeline_id
}
