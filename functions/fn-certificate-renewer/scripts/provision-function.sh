#!/usr/bin/env bash

set -euo pipefail

OCI_REGION="${OCI_REGION:-}"
OCI_AUTH_MODE="${OCI_AUTH_MODE:-resource_principal}"
OCI_CONFIG_FILE="${OCI_CONFIG_FILE:-}"
OCI_CONFIG_FILE_PROFILE="${OCI_CONFIG_FILE_PROFILE:-}"
FUNCTION_APPLICATION_ID="${FUNCTION_APPLICATION_ID:-}"
FUNCTION_IMAGE="${FUNCTION_IMAGE:-}"
FUNCTION_ENV="${FUNCTION_ENV:-}"
FUNCTION_DISPLAY_NAME="${FUNCTION_DISPLAY_NAME:-}"
FUNCTION_MEMORY_IN_MB="${FUNCTION_MEMORY_IN_MB:-512}"
FUNCTION_TIMEOUT_IN_SECONDS="${FUNCTION_TIMEOUT_IN_SECONDS:-300}"

# Valida os comandos e os parâmetros necessários para provisionar a Function.
validate_prerequisites() {
  local command_name

  for command_name in oci; do
    if ! command -v "${command_name}" >/dev/null 2>&1; then
      echo "Erro: o comando ${command_name} não está disponível." >&2
      exit 1
    fi
  done

  : "${OCI_REGION:?Defina OCI_REGION com a região da Application.}"
  : "${FUNCTION_APPLICATION_ID:?Defina FUNCTION_APPLICATION_ID com o OCID da Application.}"
  : "${FUNCTION_IMAGE:?Defina FUNCTION_IMAGE com a imagem publicada no OCIR.}"
  : "${FUNCTION_ENV:?Defina FUNCTION_ENV como production ou staging.}"

  case "${FUNCTION_ENV}" in
    production|staging)
      ;;
      
    *)
      echo "Erro: FUNCTION_ENV deve ser production ou staging." >&2
      exit 1
      ;;
  esac

  if [[ -z "${FUNCTION_DISPLAY_NAME}" ]]; then
    FUNCTION_DISPLAY_NAME="fn-certificate-renewer"
  fi

  if [[ ! "${FUNCTION_MEMORY_IN_MB}" =~ ^[0-9]+$ ]] || (( FUNCTION_MEMORY_IN_MB < 128 )); then
    echo "Erro: FUNCTION_MEMORY_IN_MB deve ser um número inteiro de pelo menos 128." >&2
    exit 1
  fi

  if [[ ! "${FUNCTION_TIMEOUT_IN_SECONDS}" =~ ^[0-9]+$ ]] || (( FUNCTION_TIMEOUT_IN_SECONDS < 1 )); then
    echo "Erro: FUNCTION_TIMEOUT_IN_SECONDS deve ser um número inteiro positivo." >&2
    exit 1
  fi
}

# Monta as opções globais de autenticação e região usadas pela OCI CLI.
configure_oci_cli() {
  OCI_OPTIONS=(--region "${OCI_REGION}" --auth "${OCI_AUTH_MODE}")

  if [[ -n "${OCI_CONFIG_FILE}" ]]; then
    OCI_OPTIONS+=(--config-file "${OCI_CONFIG_FILE}")
  fi

  if [[ -n "${OCI_CONFIG_FILE_PROFILE}" ]]; then
    OCI_OPTIONS+=(--profile "${OCI_CONFIG_FILE_PROFILE}")
  fi
}

# Executa a OCI CLI com as opções de autenticação definidas para o ambiente.
oci_cli() {
  oci "${OCI_OPTIONS[@]}" "$@"
}

# Localiza a Function pelo nome dentro da Application informada.
find_function_id() {
  local function_id

  function_id="$(oci_cli fn function list \
    --application-id "${FUNCTION_APPLICATION_ID}" \
    --display-name "${FUNCTION_DISPLAY_NAME}" \
    --all \
    --query 'data[0].id || `NONE`' \
    --raw-output)"

  if [[ "${function_id}" == "NONE" ]]; then
    function_id=""
  fi

  printf '%s' "${function_id}"
}

# Cria a Function quando ela ainda não existe na Application.
create_function() {
  local function_id

  echo "Criando a Function ${FUNCTION_DISPLAY_NAME}..."
  function_id="$(oci_cli fn function create \
    --application-id "${FUNCTION_APPLICATION_ID}" \
    --display-name "${FUNCTION_DISPLAY_NAME}" \
    --image "${FUNCTION_IMAGE}" \
    --memory-in-mbs "${FUNCTION_MEMORY_IN_MB}" \
    --timeout-in-seconds "${FUNCTION_TIMEOUT_IN_SECONDS}" \
    --query 'data.id' \
    --raw-output)"

  echo "Function criada: ${function_id}"
}

# Atualiza a imagem e os recursos da Function existente sem alterar a
# configuração herdada da Application.
update_function() {
  local function_id="$1"

  echo "Atualizando a Function ${FUNCTION_DISPLAY_NAME}..."
  oci_cli fn function update \
    --function-id "${function_id}" \
    --image "${FUNCTION_IMAGE}" \
    --memory-in-mbs "${FUNCTION_MEMORY_IN_MB}" \
    --timeout-in-seconds "${FUNCTION_TIMEOUT_IN_SECONDS}" \
    --query 'data.id' \
    --raw-output

  echo "Function atualizada: ${function_id}"
}

# Decide entre criar ou atualizar a Function de forma idempotente.
main() {
  local function_id

  validate_prerequisites
  configure_oci_cli
  function_id="$(find_function_id)"

  if [[ -z "${function_id}" ]]; then
    create_function
  else
    update_function "${function_id}"
  fi
}

main "$@"
