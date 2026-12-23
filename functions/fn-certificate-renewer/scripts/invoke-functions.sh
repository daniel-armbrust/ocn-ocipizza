#!/usr/bin/env bash

set -euo pipefail

OCI_REGION="${OCI_REGION:-}"
OCI_AUTH_MODE="${OCI_AUTH_MODE:-api_key}"
OCI_CONFIG_FILE="${OCI_CONFIG_FILE:-}"
OCI_CONFIG_FILE_PROFILE="${OCI_CONFIG_FILE_PROFILE:-}"
FUNCTION_PRODUCTION_APPLICATION_ID="${FUNCTION_PRODUCTION_APPLICATION_ID:-}"
FUNCTION_STAGING_APPLICATION_ID="${FUNCTION_STAGING_APPLICATION_ID:-}"
FUNCTION_DISPLAY_NAME="${FUNCTION_DISPLAY_NAME:-fn-certificate-renewer}"
FUNCTION_INVOKE_TYPE="${FUNCTION_INVOKE_TYPE:-detached}"
FUNCTION_PAYLOAD="${FUNCTION_PAYLOAD:-{}}"
FUNCTION_ENV="${1:-staging}"
OCI_OPTIONS=()

# Valida as ferramentas e os parâmetros necessários para invocar as Functions.
validate_prerequisites() {
  if ! command -v oci >/dev/null 2>&1; then
    echo "O comando oci é obrigatório." >&2
    exit 1
  fi

  : "${OCI_REGION:?Defina OCI_REGION com a região das Functions.}"

  case "${FUNCTION_ENV}" in
    production)
      : "${FUNCTION_PRODUCTION_APPLICATION_ID:?Defina FUNCTION_PRODUCTION_APPLICATION_ID.}"
      ;;
    staging)
      : "${FUNCTION_STAGING_APPLICATION_ID:?Defina FUNCTION_STAGING_APPLICATION_ID.}"
      ;;
    *)
      echo "O ambiente deve ser production ou staging." >&2
      exit 1
      ;;
  esac

  if [[ ! "${FUNCTION_INVOKE_TYPE}" =~ ^(sync|detached)$ ]]; then
    echo "FUNCTION_INVOKE_TYPE deve ser sync ou detached." >&2
    exit 1
  fi
}

# Monta as opções de autenticação e região usadas pela OCI CLI.
configure_oci_cli() {
  OCI_OPTIONS=(--region "${OCI_REGION}" --auth "${OCI_AUTH_MODE}")

  if [[ -n "${OCI_CONFIG_FILE}" ]]; then
    OCI_OPTIONS+=(--config-file "${OCI_CONFIG_FILE}")
  fi

  if [[ -n "${OCI_CONFIG_FILE_PROFILE}" ]]; then
    OCI_OPTIONS+=(--profile "${OCI_CONFIG_FILE_PROFILE}")
  fi
}

# Executa a OCI CLI com as opções de autenticação configuradas.
oci_cli() {
  oci "${OCI_OPTIONS[@]}" "$@"
}

# Localiza a Function pelo nome dentro da Application informada.
find_function_id() {
  local application_id="$1"
  local function_id

  function_id="$(oci_cli fn function list \
    --application-id "${application_id}" \
    --display-name "${FUNCTION_DISPLAY_NAME}" \
    --all \
    --query 'data[0].id || `NONE`' \
    --raw-output)"

  if [[ "${function_id}" == "NONE" ]]; then
    echo "Function ${FUNCTION_DISPLAY_NAME} não encontrada na Application ${application_id}." >&2
    exit 1
  fi

  printf '%s' "${function_id}"
}

# Invoca a Function do ambiente selecionado usando o payload configurado.
invoke_function() {
  local application_id="$1"
  local function_id

  function_id="$(find_function_id "${application_id}")"

  echo "Invocando ${FUNCTION_DISPLAY_NAME} de ${FUNCTION_ENV}: ${function_id}"
  oci_cli fn function invoke \
    --function-id "${function_id}" \
    --fn-invoke-type "${FUNCTION_INVOKE_TYPE}" \
    --fn-intent httprequest \
    --body "${FUNCTION_PAYLOAD}" \
    --file -
}

validate_prerequisites
configure_oci_cli

if [[ "${FUNCTION_ENV}" == "production" ]]; then
  invoke_function "${FUNCTION_PRODUCTION_APPLICATION_ID}"
else
  invoke_function "${FUNCTION_STAGING_APPLICATION_ID}"
fi
