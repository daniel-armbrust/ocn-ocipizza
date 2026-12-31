#!/usr/bin/env bash

set -euo pipefail

BUCKET_NAME="${1:-}"
OCI_REGION="${OCI_REGION:-}"
OCI_REPLICA_REGION="${OCI_REPLICA_REGION:-sa-vinhedo-1}"
OCI_NAMESPACE="${OCI_OBJECTSTORAGE_NAMESPACE:-${OBJECTSTORAGE_NAMESPACE:-}}"
OCI_OPTIONS=()
OCI_AUTH_OPTIONS=()
REPLICATION_TIMEOUT_SECONDS="${REPLICATION_TIMEOUT_SECONDS:-600}"
REPLICATION_POLL_INTERVAL_SECONDS="${REPLICATION_POLL_INTERVAL_SECONDS:-10}"

# Valida os parâmetros e os comandos necessários para esvaziar o bucket.
validate_prerequisites() {
  if ! command -v oci >/dev/null 2>&1; then
    echo "O comando oci é obrigatório." >&2
    exit 1
  fi

  if ! command -v python3 >/dev/null 2>&1; then
    echo "O comando python3 é obrigatório para interpretar a lista de objetos." >&2
    exit 1
  fi

  : "${BUCKET_NAME:?Informe o nome do bucket como primeiro argumento.}"
  : "${OCI_REGION:?Defina OCI_REGION com a região do bucket.}"
  : "${OCI_REPLICA_REGION:?Defina OCI_REPLICA_REGION com a região do bucket réplica.}"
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
    OCI_AUTH_OPTIONS+=(--auth "${OCI_AUTH_MODE}")
  fi

  if [[ -n "${OCI_CONFIG_FILE:-}" ]]; then
    OCI_AUTH_OPTIONS+=(--config-file "${OCI_CONFIG_FILE}")
  fi

  if [[ -n "${OCI_CONFIG_FILE_PROFILE:-}" ]]; then
    OCI_AUTH_OPTIONS+=(--profile "${OCI_CONFIG_FILE_PROFILE}")
  fi

  OCI_OPTIONS=(--region "${OCI_REGION}" "${OCI_AUTH_OPTIONS[@]}")
}

# Executa a OCI CLI com as opções de região e autenticação configuradas.
oci_cli() {
  oci "${OCI_OPTIONS[@]}" "$@"
}

# Executa a OCI CLI em uma região diferente mantendo a autenticação configurada.
oci_cli_in_region() {
  local region="$1"
  shift

  oci --region "${region}" "${OCI_AUTH_OPTIONS[@]}" "$@"
}

# Lista os nomes dos objetos existentes no bucket de origem.
list_source_objects() {
  local response

  if ! response="$(oci_cli os object list \
    --namespace-name "${OCI_NAMESPACE}" \
    --bucket-name "${BUCKET_NAME}" \
    --all \
    --query 'data[].name' \
    --output json)"; then
    return 1
  fi

  if [[ -z "${response}" ]]; then
    return
  fi

  python3 -c '
import json
import sys

for object_name in json.load(sys.stdin):
    print(object_name)
' <<<"${response}"
}

# Remove os objetos da origem individualmente para que cada exclusão seja
# enviada à replicação regional do Object Storage.
delete_source_objects() {
  local object_list
  local object_name
  local -a object_names=()

  if ! object_list="$(list_source_objects)"; then
    echo "Não foi possível listar os objetos do bucket ${BUCKET_NAME}." >&2
    return 1
  fi

  if [[ -n "${object_list}" ]]; then
    mapfile -t object_names <<<"${object_list}"
  fi

  if (( ${#object_names[@]} == 0 )); then
    echo "Nenhum objeto encontrado no bucket ${BUCKET_NAME}."
    return
  fi

  for object_name in "${object_names[@]}"; do
    [[ -z "${object_name}" ]] && continue

    echo "Removendo o objeto ${object_name} da região ${OCI_REGION}..."
    oci_cli os object delete \
      --namespace-name "${OCI_NAMESPACE}" \
      --bucket-name "${BUCKET_NAME}" \
      --object-name "${object_name}" \
      --force
  done
}

# Retorna a quantidade de objetos ainda presentes no bucket de destino.
replica_object_count() {
  oci_cli_in_region "${OCI_REPLICA_REGION}" os object list \
    --namespace-name "${OCI_NAMESPACE}" \
    --bucket-name "${BUCKET_NAME}" \
    --all \
    --query 'length(data || `[]`)' \
    --raw-output
}

# Aguarda a exclusão assíncrona dos objetos no bucket somente leitura de VCP.
wait_for_replica_cleanup() {
  local deadline
  local object_count

  deadline=$((SECONDS + REPLICATION_TIMEOUT_SECONDS))

  while (( SECONDS < deadline )); do
    object_count="$(replica_object_count)"

    if [[ "${object_count}" == "0" ]]; then
      echo "A réplica em ${OCI_REPLICA_REGION} foi esvaziada pela replicação."
      return
    fi

    echo "Ainda existem ${object_count} objeto(s) na réplica; aguardando replicação..."
    sleep "${REPLICATION_POLL_INTERVAL_SECONDS}"
  done

  echo "A réplica não foi esvaziada dentro de ${REPLICATION_TIMEOUT_SECONDS}s." >&2
  exit 1
}

# Remove os objetos da origem e aguarda a propagação das exclusões para a réplica.
delete_objects() {
  echo "Removendo os objetos do bucket ${BUCKET_NAME} em ${OCI_REGION}..."
  delete_source_objects
  wait_for_replica_cleanup
  echo "Objetos removidos do bucket ${BUCKET_NAME} e da réplica regional."
}

main() {
  validate_prerequisites
  configure_oci_cli
  delete_objects
}

main "$@"
