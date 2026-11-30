#
# devops/bootstrap/delivery-service/locals.tf
#

locals {
  build_source_name = "ocipizza-source"
  build_spec_file   = "services/delivery-service/bootstrap_spec.yaml"
}
