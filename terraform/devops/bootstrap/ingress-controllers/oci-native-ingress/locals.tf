# devops/bootstrap/ingress-controllers/oci-native-ingress/locals.tf

locals {
  build_source_name = "ocipizza-source"
  build_spec_file   = "kubernetes/ingress-controllers/oci-native-ingress/build_spec.yaml"
}
