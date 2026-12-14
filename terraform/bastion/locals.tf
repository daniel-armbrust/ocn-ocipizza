#
# bastion/locals.tf
#

locals {
  bastion_type = "standard"

  client_cidr_block_allow_list = coalesce(
    var.client_cidr_block_allow_list,
    ["${data.external.my_public_ip.result.ip}/32"],
  )
}
