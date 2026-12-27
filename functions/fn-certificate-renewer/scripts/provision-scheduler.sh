#!/usr/bin/env bash

set -euo pipefail

OCI_REGION="${OCI_REGION:-}"
OCI_AUTH_MODE="${OCI_AUTH_MODE:-resource_principal}"
OCI_CONFIG_FILE="${OCI_CONFIG_FILE:-}"
OCI_CONFIG_FILE_PROFILE="${OCI_CONFIG_FILE_PROFILE:-}"
OCI_COMPARTMENT_ID="${OCI_COMPARTMENT_ID:-}"
FUNCTION_ID="${FUNCTION_ID:-}"
FUNCTION_ENV="${FUNCTION_ENV:-}"
SCHEDULE_DISPLAY_NAME="${SCHEDULE_DISPLAY_NAME:-}"
SCHEDULE_DESCRIPTION="${SCHEDULE_DESCRIPTION:-}"

# 07:00 UTC corresponde a 04:00 no horário de Brasília (UTC-3).
SCHEDULE_CRON="${SCHEDULE_CRON:-0 7 * * 1}"

# Valida os comandos e os parâmetros necessários para configurar o schedule.
validate_prerequisites() {
  local command_name

  for command_name in oci python3; do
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

# Retorna os OCIDs dos schedules existentes com o nome configurado.
find_schedule_ids() {
  local schedules_json

  schedules_json="$(oci_cli resource-scheduler schedule list \
    --compartment-id "${OCI_COMPARTMENT_ID}" \
    --sort-by timeCreated \
    --sort-order ASC \
    --all \
    --output json)"

  python3 -c '
import json
import sys

payload = json.load(sys.stdin)
schedule_name = sys.argv[1]

if isinstance(payload, dict):
    data = payload.get("data", [])
    items = data.get("items", []) if isinstance(data, dict) else data
else:
    items = payload

if not isinstance(items, list):
    items = []

for schedule in items:
    if not isinstance(schedule, dict):
        continue

    display_name = schedule.get("display-name", schedule.get("displayName"))
    lifecycle_state = schedule.get("lifecycle-state", schedule.get("lifecycleState"))
    if display_name != schedule_name:
        continue
    if lifecycle_state == "DELETED":
        continue
    schedule_id = schedule.get("id")
    if schedule_id:
        print(schedule_id)
' "${SCHEDULE_DISPLAY_NAME}" <<<"${schedules_json}"
}

# Monta a lista JSON que associa o schedule à Function selecionada.
function_resource_json() {
  printf '[{"id":"%s"}]' "${FUNCTION_ID}"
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
    --force \
    --query 'data.id' \
    --raw-output

  echo "Schedule atualizado: ${schedule_id}"
}

# Remove um schedule excedente com o mesmo nome reservado para a Function.
delete_duplicate_schedule() {
  local schedule_id="$1"

  echo "Removendo schedule duplicado ${schedule_id}..."
  oci_cli resource-scheduler schedule delete \
    --schedule-id "${schedule_id}" \
    --force \
    --wait-for-state DELETED >/dev/null
}

# Decide entre criar ou atualizar o schedule e elimina duplicatas existentes.
main() {
  local schedule_ids
  local schedule_id
  local first_schedule_id=true

  validate_prerequisites
  configure_oci_cli
  schedule_ids="$(find_schedule_ids)"

  if [[ -z "${schedule_ids}" ]]; then
    create_schedule
    return 0
  fi

  while IFS= read -r schedule_id; do
    [[ -z "${schedule_id}" ]] && continue

    if [[ "${first_schedule_id}" == true ]]; then
      update_schedule "${schedule_id}"
      first_schedule_id=false
    else
      delete_duplicate_schedule "${schedule_id}"
    fi
  done <<< "${schedule_ids}"

  if [[ "${first_schedule_id}" == true ]]; then
    create_schedule
  fi
}

main "$@"
