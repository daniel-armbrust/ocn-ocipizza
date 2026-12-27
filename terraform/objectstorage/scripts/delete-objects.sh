#!/usr/bin/env bash

set -euo pipefail

BUCKET_NAME="${1:-}"
OCI_REGION="${OCI_REGION:-}"
OCI_NAMESPACE="${OCI_OBJECTSTORAGE_NAMESPACE:-${OBJECTSTORAGE_NAMESPACE:-}}"
OCI_OPTIONS=()

# Valida os parâmetros e os comandos necessários para esvaziar o bucket.
validate_prerequisites() {
  if ! command -v oci >/dev/null 2>&1; then
    echo "O comando oci é obrigatório." >&2
    exit 1
  fi

  : "${BUCKET_NAME:?Informe o nome do bucket como primeiro argumento.}"
  : "${OCI_REGION:?Defina OCI_REGION com a região do bucket.}"
  : "${OCI_NAMESPACE:?Defina OCI_OBJECTSTORAGE_NAMESPACE ou OBJECTSTORAGE_NAMESPACE.}"

  if [[ ! "${BUCKET_NAME}" =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo "Nome inválido para o bucket: ${BUCKET_NAME}." >&2
    exit 1
  fi
}

# Configura a região e os parâmetros opcionais de autenticação da OCI CLI.
configure_oci_cli() {
  OCI_OPTIONS=(--region "${OCI_REGION}")

  if [[ -n "${OCI_AUTH_MODE:-}" ]]; then
    OCI_OPTIONS+=(--auth "${OCI_AUTH_MODE}")
  fi

  if [[ -n "${OCI_CONFIG_FILE:-}" ]]; then
    OCI_OPTIONS+=(--config-file "${OCI_CONFIG_FILE}")
  fi

  if [[ -n "${OCI_CONFIG_FILE_PROFILE:-}" ]]; then
    OCI_OPTIONS+=(--profile "${OCI_CONFIG_FILE_PROFILE}")
  fi
}

# Executa a OCI CLI com as opções de região e autenticação configuradas.
oci_cli() {
  oci "${OCI_OPTIONS[@]}" "$@"
}

# Remove todos os objetos do bucket usando a operação padrão da OCI CLI.
delete_objects() {
  echo "Removendo os objetos do bucket ${BUCKET_NAME} em ${OCI_REGION}..."

  oci_cli os object bulk-delete \
    --namespace-name "${OCI_NAMESPACE}" \
    --bucket-name "${BUCKET_NAME}" \
    --force

  echo "Objetos removidos do bucket ${BUCKET_NAME}."
}

main() {
  validate_prerequisites
  configure_oci_cli
  delete_objects
}

main "$@"
