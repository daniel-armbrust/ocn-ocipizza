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

  ingress_manifest_artifacts = {
    homol_gru = {
      name = "ocipizza-ingress-manifest-homol-gru"
      path = "ocipizza-pipeline/kubernetes/homol/gru/manifest.yaml"
    }

    homol_vcp = {
      name = "ocipizza-ingress-manifest-homol-vcp"
      path = "ocipizza-pipeline/kubernetes/homol/vcp/manifest.yaml"
    }

    prod_gru = {
      name = "ocipizza-ingress-manifest-prod-gru"
      path = "ocipizza-pipeline/kubernetes/prod/gru/manifest.yaml"
    }

    prod_vcp = {
      name = "ocipizza-ingress-manifest-prod-vcp"
      path = "ocipizza-pipeline/kubernetes/prod/vcp/manifest.yaml"
    }
  }

  ingress_crd_artifacts = {
    homol = {
      name = "ocipizza-ingress-crd-homol"
      path = "ocipizza-pipeline/kubernetes/homol/crd.yaml"
    }

    prod = {
      name = "ocipizza-ingress-crd-prod"
      path = "ocipizza-pipeline/kubernetes/prod/crd.yaml"
    }
  }
}
