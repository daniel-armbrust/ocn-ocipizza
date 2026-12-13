#!/usr/bin/env bash

# Cria ou atualiza o imagePullSecret usado pelos workloads para ler o OCIR.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_SECRET_NAME="ocir-secret"
OCIR_VAULT_SECRET_NAME="ocipizza-ocir-credentials"

# Carrega as funções comuns de leitura do OCI Vault e aplicação no Kubernetes.
source "$SCRIPT_DIR/../secrets/secrets-functions.sh"

: "${OCIR_REGISTRY:=gru.ocir.io}"

initialize_secrets_script
trap cleanup_temporary_directory EXIT

ocir_credentials="$(read_vault_secret "$OCIR_VAULT_SECRET_NAME")"
ocir_username="$(jq -er '.username' <<<"$ocir_credentials")"
ocir_auth_token="$(jq -er '.authToken' <<<"$ocir_credentials")"

kubectl create secret docker-registry "$SERVICE_SECRET_NAME" \
  --namespace "$KUBERNETES_NAMESPACE" \
  --docker-server "$OCIR_REGISTRY" \
  --docker-username "$ocir_username" \
  --docker-password "$ocir_auth_token" \
  --dry-run=client \
  --output yaml \
  | kubectl apply --server-side --field-manager ocipizza-devops --filename - >/dev/null

echo "Secret $SERVICE_SECRET_NAME aplicado no namespace $KUBERNETES_NAMESPACE."
