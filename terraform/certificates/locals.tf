#
# certificates/locals.tf
#

locals {
  certificate_names = {
    production = "ocipizza-public-tls-production-${var.region_key}"
    staging    = "ocipizza-public-tls-staging-${var.region_key}"
  }
}
