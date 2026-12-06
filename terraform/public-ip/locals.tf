#
# public-ip/locals.tf
#

locals {
  # Segue o padrão ocipizza-lb-<região>-<ambiente>.
  display_name = "ocipizza-lb-${var.region_key}-${var.environment}"
}
