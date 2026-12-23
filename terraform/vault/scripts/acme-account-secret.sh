#!/usr/bin/env bash

# Gera e armazena no OCI Vault a chave privada da conta ACME.

set -euo pipefail

ACTION="${1:-apply}"
ACME_ENVIRONMENT="${2:-prod}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ACME_ACCOUNT_SECRET_NAME="${ACME_ACCOUNT_SECRET_NAME:-}"
ACME_DIRECTORY_URL="${ACME_DIRECTORY_URL:-}"
ACME_PRODUCTION_DIRECTORY_URL="https://acme-v02.api.letsencrypt.org/directory"
ACME_STAGING_DIRECTORY_URL="https://acme-staging-v02.api.letsencrypt.org/directory"

# Carrega as funções compartilhadas de integração com o OCI Vault.
source "$SCRIPT_DIR/vault.sh"

# Define os padrões de nome e diretório da conta para o ambiente ACME informado.
configure_acme_environment() {
  case "$ACME_ENVIRONMENT" in
    prod)
      ACME_ACCOUNT_SECRET_NAME="${ACME_ACCOUNT_SECRET_NAME:-ocipizza-acme-account}"
      ACME_DIRECTORY_URL="${ACME_DIRECTORY_URL:-$ACME_PRODUCTION_DIRECTORY_URL}"
      ;;

    staging)
      ACME_ACCOUNT_SECRET_NAME="${ACME_ACCOUNT_SECRET_NAME:-ocipizza-acme-account-staging}"
      ACME_DIRECTORY_URL="${ACME_DIRECTORY_URL:-$ACME_STAGING_DIRECTORY_URL}"
      ;;

    *)
      echo "Ambiente ACME inválido: $ACME_ENVIRONMENT. Use prod ou staging." >&2
      return 1
      ;;
  esac
}

# Gera o documento JSON que identifica a conta ACME sem expor a chave privada.
generate_acme_account_secret() {
  local private_key

  private_key="$(openssl genpkey \
    -algorithm RSA \
    -pkeyopt rsa_keygen_bits:4096 \
    2>/dev/null)"

  jq -cn \
    --arg directory_url "$ACME_DIRECTORY_URL" \
    --arg private_key_pem "$private_key" \
    '{
      version: 1,
      directory_url: $directory_url,
      private_key_pem: ($private_key_pem + "\n")
    }'
}

if [[ "$ACTION" == "destroy" ]]; then
  echo "O Secret da conta ACME é persistente; nenhuma ação será executada no destroy."
  exit 0
fi

if [[ "$ACTION" != "apply" ]]; then
  echo "Ação inválida: $ACTION. Use apply ou destroy." >&2
  exit 1
fi

: "${OCI_COMPARTMENT_ID:=${TF_VAR_compartment_id:-${COMPARTMENT_ID:-}}}"
: "${OCI_COMPARTMENT_ID:?Defina OCI_COMPARTMENT_ID ou TF_VAR_compartment_id.}"
COMPARTMENT_ID="$OCI_COMPARTMENT_ID"
: "${OCI_REGION:?Defina OCI_REGION.}"

configure_acme_environment

if [[ ! "$ACME_ACCOUNT_SECRET_NAME" =~ ^[a-zA-Z0-9._-]+$ ]]; then
  echo "Nome inválido para o Secret da conta ACME: $ACME_ACCOUNT_SECRET_NAME." >&2
  exit 1
fi

if [[ ! "$ACME_DIRECTORY_URL" =~ ^https:// ]]; then
  echo "ACME_DIRECTORY_URL deve utilizar HTTPS." >&2
  exit 1
fi

display_secret_banner "Gerando e salvando a conta ACME de $ACME_ENVIRONMENT no OCI Vault"
validate_commands oci jq base64 openssl
configure_oci_cli
resolve_vault_resources

create_generated_secret_if_absent \
  "$ACME_ACCOUNT_SECRET_NAME" \
  "Chave privada da conta ACME utilizada na emissão dos certificados públicos." \
  generate_acme_account_secret >/dev/null

echo "Secret da conta ACME de $ACME_ENVIRONMENT disponível no OCI Vault."
