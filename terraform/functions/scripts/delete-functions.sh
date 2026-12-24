#!/usr/bin/env bash

set -euo pipefail

FUNCTION_APPLICATION_ID="${1:-${FUNCTION_APPLICATION_ID:-}}"
OCI_REGION="${OCI_REGION:-}"
OCI_AUTH_MODE="${OCI_AUTH_MODE:-}"
OCI_CONFIG_FILE="${OCI_CONFIG_FILE:-}"
OCI_CONFIG_FILE_PROFILE="${OCI_CONFIG_FILE_PROFILE:-}"
OCI_OPTIONS=()

# Obtém a região regional a partir do OCID da Application quando necessário.
derive_region_from_application_id() {
  local region

  if [[ -n "${OCI_REGION}" ]]; then
    return 0
  fi

  IFS='.' read -r _ _ _ region _ <<< "${FUNCTION_APPLICATION_ID}"
  OCI_REGION="${region:-}"
}

# Valida os comandos e os parâmetros necessários para remover as Functions.
validate_prerequisites() {
  if ! command -v oci >/dev/null 2>&1; then
    echo "O comando oci é obrigatório." >&2
    exit 1
  fi

  : "${FUNCTION_APPLICATION_ID:?Defina FUNCTION_APPLICATION_ID ou informe o OCID como primeiro argumento.}"
  derive_region_from_application_id
  : "${OCI_REGION:?Defina OCI_REGION.}"
}

# Configura as opções de região e autenticação utilizadas pela OCI CLI.
configure_oci_cli() {
  OCI_OPTIONS=(--region "${OCI_REGION}")

  if [[ -n "${OCI_AUTH_MODE}" ]]; then
    OCI_OPTIONS+=(--auth "${OCI_AUTH_MODE}")
  fi

  if [[ -n "${OCI_CONFIG_FILE}" ]]; then
    OCI_OPTIONS+=(--config-file "${OCI_CONFIG_FILE}")
  fi

  if [[ -n "${OCI_CONFIG_FILE_PROFILE}" ]]; then
    OCI_OPTIONS+=(--profile "${OCI_CONFIG_FILE_PROFILE}")
  fi
}

# Executa a OCI CLI com as opções configuradas para esta operação.
oci_cli() {
  oci "${OCI_OPTIONS[@]}" "$@"
}

# Lista os OCIDs das Functions vinculadas à Application.
list_function_ids() {
  oci_cli fn function list \
    --application-id "${FUNCTION_APPLICATION_ID}" \
    --all \
    --query 'join(`\n`, data[].id)' \
    --raw-output
}

# Exclui uma Function e aguarda a conclusão da operação no OCI Functions.
delete_function() {
  local function_id="$1"

  echo "Removendo a Function ${function_id}..."
  oci_cli fn function delete \
    --function-id "${function_id}" \
    --force \
    --wait-for-state DELETED >/dev/null
  echo "Function ${function_id} removida."
}

# Remove todas as Functions da Application de forma idempotente.
main() {
  local function_ids
  local function_id

  validate_prerequisites
  configure_oci_cli

  function_ids="$(list_function_ids)"

  if [[ -z "${function_ids}" || "${function_ids}" == "Query returned empty result, no output to show." ]]; then
    echo "Nenhuma Function encontrada na Application ${FUNCTION_APPLICATION_ID}."
    return 0
  fi

  while IFS= read -r function_id; do
    [[ -z "${function_id}" ]] && continue
    delete_function "${function_id}"
  done <<< "${function_ids}"
}

main "$@"
