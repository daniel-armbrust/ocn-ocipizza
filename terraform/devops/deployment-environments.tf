#
# devops/deployment-environments.tf
#

resource "oci_devops_deploy_environment" "oke_gru" {
  project_id              = oci_devops_project.ocipizza.id
  display_name            = "oke-gru"
  description             = "Cluster OKE de GRU usado pelos Deployment Pipelines via VCN-SERVICES."
  deploy_environment_type = "OKE_CLUSTER"
  cluster_id              = var.oke_gru_cluster_id

  network_channel {
    network_channel_type = "PRIVATE_ENDPOINT_CHANNEL"
    subnet_id            = var.oke_gru_deploy_environment_subnet_id
  }
}

resource "oci_devops_deploy_environment" "oke_vcp" {
  project_id              = oci_devops_project.ocipizza.id
  display_name            = "oke-vcp"
  description             = "Cluster OKE de VCP usado pelos Deployment Pipelines via VCN-SERVICES de VCP."
  deploy_environment_type = "OKE_CLUSTER"
  cluster_id              = var.oke_vcp_cluster_id

  network_channel {
    network_channel_type = "PRIVATE_ENDPOINT_CHANNEL"
    subnet_id            = var.oke_vcp_deploy_environment_subnet_id
  }
}
