#
# devops/ocipizza-pipeline/bootstrap/providers.tf
#

terraform {
  required_providers {
    oci = {
      source = "oracle/oci"
    }
  }
}
