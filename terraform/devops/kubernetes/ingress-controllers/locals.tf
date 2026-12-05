#
# devops/kubernetes/ingress-controllers/locals.tf
#

locals {
  # Nome usado para identificar o Code Repository dentro dos Managed Builds.
  build_source_name = "ocipizza-source"

  # Cada ambiente possui um Build Spec próprio para manter o fluxo explícito.
  build_spec_files = {
    prod  = "kubernetes/ingress-controllers/oci-native-ingress/build_spec_prod.yaml"
    homol = "kubernetes/ingress-controllers/oci-native-ingress/build_spec_homol.yaml"
  }
}
