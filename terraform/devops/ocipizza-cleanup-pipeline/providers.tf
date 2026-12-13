#
# devops/ocipizza-cleanup-pipeline/providers.tf
#

terraform {
  required_providers {
    oci = {
      source = "oracle/oci"
    }
  }
}
