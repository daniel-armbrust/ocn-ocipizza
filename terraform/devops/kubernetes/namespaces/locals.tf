#
# devops/kubernetes/namespaces/locals.tf
#

locals {
  # Nome usado para identificar o Code Repository dentro do Managed Build.
  build_source_name = "ocipizza-source"

  build_spec_files = {
    prod  = "kubernetes/namespaces/build_spec_prod.yaml"
    homol = "kubernetes/namespaces/build_spec_homol.yaml"
  }
}
