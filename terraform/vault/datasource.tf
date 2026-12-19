#
# vault/datasource.tf
#

# As consultas abaixo recuperam somente os OCIDs necessários aos demais
# módulos. Vault, chave e Secret não são administrados como resources.
data "oci_kms_vaults" "ocipizza" {
  compartment_id = var.compartment_id

  depends_on = [terraform_data.vault]
}

data "oci_kms_keys" "ocipizza" {
  compartment_id      = var.compartment_id
  management_endpoint = local.vault.management_endpoint

  filter {
    name   = "display_name"
    values = [local.key_name]
  }

  filter {
    name   = "state"
    values = ["ENABLED"]
  }

  depends_on = [terraform_data.vault]
}

data "oci_vault_secrets" "github_pat" {
  compartment_id = var.compartment_id
  name           = local.secret_name
  state          = "ACTIVE"
  vault_id       = local.vault.id

  depends_on = [terraform_data.github_pat]
}

data "oci_vault_secrets" "ocir_credentials" {
  compartment_id = var.compartment_id
  name           = local.ocir_credentials_secret_name
  state          = "ACTIVE"
  vault_id       = local.vault.id

  depends_on = [terraform_data.ocir_credentials]
}

data "oci_vault_secrets" "acme_account" {
  compartment_id = var.compartment_id
  name           = local.acme_account_secret_name
  state          = "ACTIVE"
  vault_id       = local.vault.id

  depends_on = [terraform_data.acme_account_secret]
}

data "oci_vault_secrets" "acme_staging_account" {
  compartment_id = var.compartment_id
  name           = local.acme_staging_account_secret_name
  state          = "ACTIVE"
  vault_id       = local.vault.id

  depends_on = [terraform_data.acme_staging_account_secret]
}

# Gera ou recupera as credenciais persistentes do MySQL. O resultado sensível
# é consumido pelos DB Systems e permanece no state por decisão do projeto.
data "external" "database_credentials" {
  program = ["bash", "${path.module}/scripts/database-secrets.sh"]

  query = {
    compartment_id = var.compartment_id
    region         = var.region
  }

  depends_on = [terraform_data.vault]
}

data "oci_vault_secrets" "mysql_admin_credentials" {
  compartment_id = var.compartment_id
  name           = local.mysql_admin_secret_name
  state          = "ACTIVE"
  vault_id       = local.vault.id

  depends_on = [data.external.database_credentials]
}

data "oci_vault_secrets" "mysql_replication_credentials" {
  compartment_id = var.compartment_id
  name           = local.mysql_replication_secret_name
  state          = "ACTIVE"
  vault_id       = local.vault.id

  depends_on = [data.external.database_credentials]
}

data "oci_vault_secrets" "user_service_database_credentials" {
  compartment_id = var.compartment_id
  name           = local.user_service_database_secret_name
  state          = "ACTIVE"
  vault_id       = local.vault.id

  depends_on = [data.external.database_credentials]
}

data "oci_vault_secrets" "user_service_jwt_private_key" {
  for_each       = local.jwt_private_key_secret_names
  compartment_id = var.compartment_id
  name           = each.value
  state          = "ACTIVE"
  vault_id       = local.vault.id

  depends_on = [terraform_data.jwt_keys]
}
