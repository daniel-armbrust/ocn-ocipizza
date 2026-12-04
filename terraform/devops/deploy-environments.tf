#
# devops/deploy-environments.tf
#

# Ambientes OKE compartilhados pelos Deployment Pipelines dos microsserviços.
module "deploy_environments" {
  source = "./deploy-environments"

  project_id                           = oci_devops_project.ocipizza.id
  oke_gru_cluster_id                   = var.oke_gru_cluster_id
  oke_vcp_cluster_id                   = var.oke_vcp_cluster_id
  oke_gru_deploy_environment_subnet_id = var.oke_gru_deploy_environment_subnet_id
  oke_vcp_deploy_environment_subnet_id = var.oke_vcp_deploy_environment_subnet_id
  network_channel_type                 = var.deploy_environment_network_channel_type
}
