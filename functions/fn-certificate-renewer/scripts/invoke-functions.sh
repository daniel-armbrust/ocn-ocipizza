#!/usr/bin/env bash

set -euo pipefail

OCI_REGION="${OCI_REGION:-sa-saopaulo-1}"
OCI_AUTH_MODE="${OCI_AUTH_MODE:-api_key}"
OCI_CONFIG_FILE="${OCI_CONFIG_FILE:-}"
OCI_CONFIG_FILE_PROFILE="${OCI_CONFIG_FILE_PROFILE:-}"
OCI_COMPARTMENT_ID="${OCI_COMPARTMENT_ID:-}"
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
  : "${OCI_COMPARTMENT_ID:?Defina OCI_COMPARTMENT_ID com o OCID do compartment.}"

  if [[ ! "${FUNCTION_ENV}" =~ ^(production|staging)$ ]]; then
    echo "O ambiente deve ser production ou staging." >&2
    exit 1
  fi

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

# Localiza a Application criada pelo Terraform usando seu nome determinístico.
find_application_id() {
  local application_name="appl-certificate-renewer-${FUNCTION_ENV}"
  local application_id

  application_id="$(oci_cli fn application list \
    --compartment-id "${OCI_COMPARTMENT_ID}" \
    --display-name "${application_name}" \
    --all \
    --query 'data[0].id || `NONE`' \
    --raw-output)"

  if [[ "${application_id}" == "NONE" ]]; then
    echo "Application ${application_name} não encontrada." >&2
    exit 1
  fi

  printf '%s' "${application_id}"
}

# Localiza a Function pelo nome dentro da Application informada.
find_function_id() {
  local application_id="$1"
  local function_id

  function_id="$(oci_cli fn function list \
    --application-id "${application_id}" \
    --display-name "${FUNCTION_DISPLAY_NAME}" \
    --all \
    --query 'data[0].id || data.items[0].id || `NONE`' \
    --raw-output)"

  if [[ -z "${function_id}" || "${function_id}" == "NONE" ]]; then
    echo "Function ${FUNCTION_DISPLAY_NAME} não encontrada na Application ${application_id}." >&2
    exit 1
  fi

  printf '%s' "${function_id}"
}

# Invoca a Function do ambiente selecionado usando o payload configurado.
invoke_function() {
  local application_id
  local function_id

  application_id="$(find_application_id)"
  function_id="$(find_function_id "${application_id}")"

  echo "Invocando ${FUNCTION_DISPLAY_NAME} de ${FUNCTION_ENV}: ${function_id}" >&2
  oci_cli fn function invoke \
    --function-id "${function_id}" \
    --fn-invoke-type "${FUNCTION_INVOKE_TYPE}" \
    --fn-intent httprequest \
    --body "${FUNCTION_PAYLOAD}" \
    --file -
}

validate_prerequisites
configure_oci_cli

invoke_function
