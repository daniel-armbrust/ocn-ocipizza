#!/usr/bin/env bash

set -euo pipefail

SCHEDULE_NAME="${1:-}"
OCI_OPTIONS=()

# Valida os argumentos e os comandos necessários para remover o schedule.
validate_prerequisites() {
  if ! command -v oci >/dev/null 2>&1; then
    echo "O comando oci é obrigatório." >&2
    exit 1
  fi

  if [[ -z "${SCHEDULE_NAME}" ]]; then
    echo "Informe o nome do schedule." >&2
    exit 1
  fi

  OCI_COMPARTMENT_ID="${OCI_COMPARTMENT_ID:-${TF_VAR_compartment_id:-${COMPARTMENT_ID:-}}}"
  : "${OCI_COMPARTMENT_ID:?Defina OCI_COMPARTMENT_ID ou TF_VAR_compartment_id.}"
  : "${OCI_REGION:?Defina OCI_REGION.}"

  if [[ ! "${SCHEDULE_NAME}" =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo "Nome inválido para o schedule: ${SCHEDULE_NAME}." >&2
    exit 1
  fi
}

# Configura a região e, quando informados, os parâmetros de autenticação da OCI CLI.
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

# Executa a OCI CLI com as opções configuradas para o ambiente.
oci_cli() {
  oci "${OCI_OPTIONS[@]}" "$@"
}

# Localiza todos os schedules não excluídos que possuem o nome informado.
find_schedule_ids() {
  local command_output
  local command_status

  set +e
  command_output="$(oci_cli resource-scheduler schedule list \
    --compartment-id "${OCI_COMPARTMENT_ID}" \
    --display-name "${SCHEDULE_NAME}" \
    --all \
    --query 'join(`\n`, data.items[?"lifecycle-state" != `DELETED`].id)' \
    --raw-output 2>&1)"
  command_status=$?
  set -e

  if ((command_status != 0)); then
    if [[ "${command_output}" == *"Query returned empty result"* ]]; then
      return 0
    fi

    printf '%s\n' "${command_output}" >&2
    return "${command_status}"
  fi

  printf '%s\n' "${command_output}"
}

# Remove o schedule externo quando ele existir.
delete_schedule() {
  local schedule_id="$1"

  oci_cli resource-scheduler schedule delete \
    --schedule-id "${schedule_id}" \
    --force

  echo "Schedule ${SCHEDULE_NAME} removido."
}

# Localiza e remove o schedule criado anteriormente pelo pipeline.
main() {
  local schedule_ids
  local schedule_id

  validate_prerequisites
  configure_oci_cli
  schedule_ids="$(find_schedule_ids)"

  if [[ -z "${schedule_ids}" ]]; then
    echo "Schedule ${SCHEDULE_NAME} não encontrado; nenhuma exclusão necessária."
    return 0
  fi

  while IFS= read -r schedule_id; do
    [[ -z "${schedule_id}" ]] && continue
    delete_schedule "${schedule_id}"
  done <<< "${schedule_ids}"
}

main "$@"
