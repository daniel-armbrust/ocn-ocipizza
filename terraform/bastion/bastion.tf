#
# bastion/bastion.tf
#

# O Bastion usa a subnet privada do endpoint do Kubernetes API na VCN-OKE.
resource "oci_bastion_bastion" "this" {
  bastion_type                 = local.bastion_type
  compartment_id               = var.compartment_id
  name                         = var.bastion_name
  target_subnet_id             = var.target_subnet_id
  client_cidr_block_allow_list = local.client_cidr_block_allow_list
  max_session_ttl_in_seconds   = var.max_session_ttl_in_seconds
}
