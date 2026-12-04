#
# public-ip/locals.tf
#

locals {
  # Nome administrativo do endereço reservado para o load balancer.
  display_name = var.environment == "prod" ? "lb-${var.region_key}" : "lb-${var.region_key}-${var.environment}"
}
