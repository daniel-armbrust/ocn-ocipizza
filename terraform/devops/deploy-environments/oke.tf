#
# devops/deploy-environments/oke.tf
#

# Ambiente de deployment que referencia o cluster OKE ativo em GRU.
resource "oci_devops_deploy_environment" "oke_gru" {
  project_id              = var.project_id
  display_name            = "oke-gru"
  description             = "Cluster OKE de São Paulo usado pelos Deployment Pipelines."
  deploy_environment_type = "OKE_CLUSTER"
  cluster_id              = var.oke_gru_cluster_id

  network_channel {
    network_channel_type = var.network_channel_type
    subnet_id            = var.oke_gru_deploy_environment_subnet_id
  }
}

# Ambiente de deployment que referencia o cluster OKE ativo em VCP.
# resource "oci_devops_deploy_environment" "oke_vcp" {
#   project_id              = var.project_id
#   display_name            = "oke-vcp"
#   description             = "Cluster OKE de Vinhedo usado pelos Deployment Pipelines."
#   deploy_environment_type = "OKE_CLUSTER"
#   cluster_id              = var.oke_vcp_cluster_id

#   network_channel {
#     network_channel_type = var.network_channel_type
#     subnet_id            = var.oke_vcp_deploy_environment_subnet_id
#   }
# }
