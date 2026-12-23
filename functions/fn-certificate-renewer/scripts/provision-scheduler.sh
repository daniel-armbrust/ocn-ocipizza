#!/usr/bin/env bash

set -euo pipefail

OCI_REGION="${OCI_REGION:-}"
OCI_AUTH_MODE="${OCI_AUTH_MODE:-instance_principal}"
OCI_CONFIG_FILE="${OCI_CONFIG_FILE:-}"
OCI_CONFIG_FILE_PROFILE="${OCI_CONFIG_FILE_PROFILE:-}"
OCI_COMPARTMENT_ID="${OCI_COMPARTMENT_ID:-}"
FUNCTION_ID="${FUNCTION_ID:-}"
FUNCTION_ENV="${FUNCTION_ENV:-}"
SCHEDULE_DISPLAY_NAME="${SCHEDULE_DISPLAY_NAME:-}"
SCHEDULE_DESCRIPTION="${SCHEDULE_DESCRIPTION:-}"

# 07:00 UTC corresponde a 04:00 no horário de Brasília (UTC-3).
SCHEDULE_CRON="${SCHEDULE_CRON:-0 7 * * 1}"
SCHEDULE_TIME_ZONE="${SCHEDULE_TIME_ZONE:-UTC}"

# Valida os comandos e os parâmetros necessários para configurar o schedule.
validate_prerequisites() {
  local command_name

  for command_name in oci jq; do
    if ! command -v "${command_name}" >/dev/null 2>&1; then
      echo "Erro: o comando ${command_name} não está disponível." >&2
      exit 1
    fi
  done

  : "${OCI_REGION:?Defina OCI_REGION com a região da Function.}"
  : "${OCI_COMPARTMENT_ID:?Defina OCI_COMPARTMENT_ID com o OCID do compartment.}"
  : "${FUNCTION_ID:?Defina FUNCTION_ID com o OCID da Function.}"
  : "${FUNCTION_ENV:?Defina FUNCTION_ENV como production ou staging.}"

  case "${FUNCTION_ENV}" in
    production|staging)
      ;;
    *)
      echo "Erro: FUNCTION_ENV deve ser production ou staging." >&2
      exit 1
      ;;
  esac

  if [[ -z "${SCHEDULE_DISPLAY_NAME}" ]]; then
    SCHEDULE_DISPLAY_NAME="sched-fn-certificate-renewer-${FUNCTION_ENV}"
  fi

  if [[ -z "${SCHEDULE_DESCRIPTION}" ]]; then
    SCHEDULE_DESCRIPTION="Executa a Function fn-certificate-renewer de ${FUNCTION_ENV} semanalmente."
  fi

  if [[ "${SCHEDULE_TIME_ZONE}" != "UTC" ]]; then
    echo "Erro: SCHEDULE_TIME_ZONE deve ser UTC para este schedule." >&2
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

# Retorna o OCID do schedule existente com o nome configurado.
find_schedule_id() {
  oci_cli resource-scheduler schedule list \
    --compartment-id "${OCI_COMPARTMENT_ID}" \
    --display-name "${SCHEDULE_DISPLAY_NAME}" \
    --all \
    --output json |
    jq -r --arg schedule_name "${SCHEDULE_DISPLAY_NAME}" \
      '.data[] | select(."display-name" == $schedule_name) | .id' |
    head -n 1
}

# Monta a lista JSON que associa o schedule à Function selecionada.
function_resource_json() {
  jq -cn --arg function_id "${FUNCTION_ID}" '[{id: $function_id}]'
}

# Cria o schedule semanal da Function.
create_schedule() {
  local schedule_id

  echo "Criando o schedule ${SCHEDULE_DISPLAY_NAME}..."
  schedule_id="$(oci_cli resource-scheduler schedule create \
    --action START_RESOURCE \
    --compartment-id "${OCI_COMPARTMENT_ID}" \
    --display-name "${SCHEDULE_DISPLAY_NAME}" \
    --description "${SCHEDULE_DESCRIPTION}" \
    --resources "$(function_resource_json)" \
    --recurrence-type CRON \
    --recurrence-details "${SCHEDULE_CRON}" \
    --local-time-zone "${SCHEDULE_TIME_ZONE}" \
    --query 'data.id' \
    --raw-output)"

  echo "Schedule criado: ${schedule_id}"
}

# Atualiza o schedule existente sem criar duplicidade.
update_schedule() {
  local schedule_id="$1"

  echo "Atualizando o schedule ${SCHEDULE_DISPLAY_NAME}..."
  oci_cli resource-scheduler schedule update \
    --schedule-id "${schedule_id}" \
    --action START_RESOURCE \
    --display-name "${SCHEDULE_DISPLAY_NAME}" \
    --description "${SCHEDULE_DESCRIPTION}" \
    --resources "$(function_resource_json)" \
    --recurrence-type CRON \
    --recurrence-details "${SCHEDULE_CRON}" \
    --local-time-zone "${SCHEDULE_TIME_ZONE}" \
    --query 'data.id' \
    --raw-output

  echo "Schedule atualizado: ${schedule_id}"
}

# Decide entre criar ou atualizar o schedule de forma idempotente.
main() {
  local schedule_id

  validate_prerequisites
  configure_oci_cli
  schedule_id="$(find_schedule_id)"

  if [[ -z "${schedule_id}" ]]; then
    create_schedule
  else
    update_schedule "${schedule_id}"
  fi
}

main "$@"
