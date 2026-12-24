#
# functions/locals.tf
#

locals {
  application_name = "appl-certificate-renewer-${var.function_env}"

  # Cada Application recebe a configuração completa de um único ambiente.
  application_config = merge(
    {
      FUNCTION_NAME                    = "fn-certificate-renewer"
      FUNCTION_ENV                     = var.function_env
      OCI_COMPARTMENT_ID               = var.compartment_id
      OCI_DNS_ZONE_ID                  = var.oci_dns_zone_id
      OCI_ACME_ACCOUNT_SECRET_ID       = var.oci_acme_account_secret_id
      OCI_CERTIFICATE_NAME             = var.oci_certificate_name
      CERTIFICATE_DOMAIN               = var.certificate_domain
      ACME_EMAIL                       = var.acme_email
      ACME_DIRECTORY_URL               = var.acme_directory_url
      RENEW_BEFORE_DAYS                = tostring(var.renew_before_days)
      DNS_TTL_SECONDS                  = tostring(var.dns_ttl_seconds)
      DNS_PROPAGATION_TIMEOUT_SECONDS  = tostring(var.dns_propagation_timeout_seconds)
      DNS_PROPAGATION_INTERVAL_SECONDS = tostring(var.dns_propagation_interval_seconds)
      DNS_RESOLVER_NAMESERVERS         = jsonencode(var.dns_resolver_nameservers)
      LOG_LEVEL                        = var.log_level
      OCI_SECONDARY_CERTIFICATE_NAME   = var.oci_secondary_certificate_name
      OCI_SECONDARY_REGION             = var.oci_secondary_region
    }
  )
}
