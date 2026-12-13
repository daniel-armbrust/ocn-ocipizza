#
# devops/ocipizza-pipeline/kubernetes/locals.tf
#

locals {
  build_source_name = "ocipizza-source"

  environments = {
    homol = {
      namespace_build_spec = "kubernetes/namespaces/build_spec_homol.yaml"
      secrets_build_spec   = "kubernetes/secrets/build_spec_homol.yaml"
      ingress_build_spec   = "kubernetes/ingress-controllers/oci-native-ingress/build_spec_install_homol.yaml"
    }

    prod = {
      namespace_build_spec = "kubernetes/namespaces/build_spec_prod.yaml"
      secrets_build_spec   = "kubernetes/secrets/build_spec_prod.yaml"
      ingress_build_spec   = "kubernetes/ingress-controllers/oci-native-ingress/build_spec_install_prod.yaml"
    }
  }
}
