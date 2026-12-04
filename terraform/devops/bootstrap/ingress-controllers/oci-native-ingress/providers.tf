# devops/bootstrap/ingress-controllers/oci-native-ingress/providers.tf

terraform {
  required_providers {
    oci = {
      source = "oracle/oci"
    }
  }
}
