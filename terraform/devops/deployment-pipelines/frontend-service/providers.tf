#
# devops/deployment-pipelines/frontend-service/providers.tf
#

terraform {
  required_providers {
    oci = {
      source = "oracle/oci"
    }
  }
}
