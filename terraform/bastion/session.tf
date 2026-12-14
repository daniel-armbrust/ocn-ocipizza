#
# bastion/session.tf
#

# A sessão encaminha uma porta local para o endpoint privado do Kubernetes API.
resource "oci_bastion_session" "kubernetes_api_port_forward" {
  bastion_id             = oci_bastion_bastion.this.id
  display_name           = var.session_name
  session_ttl_in_seconds = var.session_ttl_in_seconds

  key_details {
    public_key_content = var.ssh_public_key
  }

  target_resource_details {
    session_type                       = "PORT_FORWARDING"
    target_resource_port               = var.target_port
    target_resource_private_ip_address = var.kubernetes_api_private_ip
  }
}
