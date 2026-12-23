# devops/fn-certificate-renewer/locals.tf
#

locals {
  build_source_name         = "ocipizza-source"
  build_spec_file           = "functions/fn-certificate-renewer/build_spec.yaml"
  provision_build_spec_file = "functions/fn-certificate-renewer/provision_build_spec.yaml"
  output_artifact_name      = "fn-certificate-renewer-image"
}
