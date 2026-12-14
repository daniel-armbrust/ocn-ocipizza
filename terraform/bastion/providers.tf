#
# bastion/providers.tf
#

terraform {
  required_providers {
    oci = {
      source = "oracle/oci"
    }

    external = {
      source = "hashicorp/external"
    }
  }
}
