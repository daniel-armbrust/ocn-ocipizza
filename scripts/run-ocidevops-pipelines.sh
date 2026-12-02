#!/usr/bin/env bash

# Executa manualmente, em paralelo, os pipelines de build e bootstrap.

set -euo pipefail

# Configurações padrão do projeto OCI DevOps.
readonly DEFAULT_REGION="sa-saopaulo-1"
readonly BOOTSTRAP_PIPELINE_NAME="bootstrap-ocipizza"

readonly DEFAULT_SERVICES=(
  admin-service
  chatbot-service
  delivery-service
  frontend-service
  notification-service
  pizza-service
  user-service
)

project_id="${OCI_DEVOPS_PROJECT_ID:-}"
oci_region="${OCI_DEVOPS_REGION:-${OCI_CLI_REGION:-${DEFAULT_REGION}}}"
services_csv=""
wait_for_completion=false
temporary_directory=""

# Exibe a forma de utilização do script.
usage() {
  cat <<'EOF'
  
 ██████╗  ██████╗██╗    ██████╗ ██╗███████╗███████╗ █████╗
██╔═══██╗██╔════╝██║    ██╔══██╗██║╚══███╔╝╚══███╔╝██╔══██╗
██║   ██║██║     ██║    ██████╔╝██║  ███╔╝   ███╔╝ ███████║
██║   ██║██║     ██║    ██╔═══╝ ██║ ███╔╝   ███╔╝  ██╔══██║
╚██████╔╝╚██████╗██║    ██║     ██║███████╗███████╗██║  ██║
 ╚═════╝  ╚═════╝╚═╝    ╚═╝     ╚═╝╚══════╝╚══════╝╚═╝  ╚═╝

   OCI Pizza - Execução dos Pipelines OCI DevOps

Uso:
  scripts/run-ocidevops-pipelines.sh [opções]

Executa em paralelo os Build Pipelines dos serviços e o pipeline de bootstrap
bootstrap-ocipizza.

Opções:
  --project-id <ocid>       OCID do projeto OCI DevOps.
  --region <região>        Região do projeto DevOps. Padrão: sa-saopaulo-1.
  --services <lista>       Serviços separados por vírgula. Padrão: todos.
  --wait                   Aguarda cada Build Run terminar.
  -h, --help               Exibe esta ajuda.

Variável de ambiente:
  OCI_DEVOPS_PROJECT_ID    Pode ser usada em vez de --project-id.

Exemplos:
  OCI_DEVOPS_PROJECT_ID=ocid1.devopsproject... scripts/run-ocidevops-pipelines.sh
  scripts/run-ocidevops-pipelines.sh --project-id ocid1.devopsproject... --wait
  scripts/run-ocidevops-pipelines.sh --project-id ocid1.devopsproject... \
    --services pizza-service,user-service
EOF
}

# Interrompe a execução com uma mensagem padronizada.
fail() {
  echo "Erro: $*" >&2
  exit 1
}

# Verifica se um comando obrigatório está disponível no ambiente local.
require_command() {
  local command_name="$1"

  command -v "${command_name}" >/dev/null 2>&1 || \
    fail "comando obrigatório não encontrado: ${command_name}"
}

# Valida se o serviço informado possui um Build Pipeline neste módulo Terraform.
is_supported_service() {
  local requested_service="$1"
  local service

  for service in "${DEFAULT_SERVICES[@]}"; do
    [[ "${service}" == "${requested_service}" ]] && return 0
  done

  return 1
}

# Localiza o OCID do Build Pipeline pelo nome dentro do projeto DevOps.
resolve_pipeline_id() {
  local pipeline_name="$1"
  local pipelines_json

  pipelines_json="$(
    oci --region "${oci_region}" devops build-pipeline list \
      --project-id "${project_id}" \
      --all
  )"

  jq -er --arg pipeline_name "${pipeline_name}" \
    '[.data | flatten[] | select(type == "object" and .["display-name"] == $pipeline_name) | .id][0] // empty' \
    <<<"${pipelines_json}"
}

# Cria um Build Run para um pipeline e registra o OCID retornado pelo OCI DevOps.
start_pipeline_run() {
  local pipeline_name="$1"
  local pipeline_id
  local display_name
  local build_run_id

  if ! pipeline_id="$(resolve_pipeline_id "${pipeline_name}")" || [[ -z "${pipeline_id}" ]]; then
    echo "Erro: Build Pipeline não encontrado para ${pipeline_name}" >&2
    return 1
  fi

  display_name="manual-${pipeline_name}-$(date -u +%Y%m%dT%H%M%SZ)"
  echo "Iniciando ${pipeline_name}..."

  if [[ "${wait_for_completion}" == true ]]; then
    build_run_id="$(
      oci --region "${oci_region}" devops build-run create \
        --build-pipeline-id "${pipeline_id}" \
        --display-name "${display_name}" \
        --wait-for-state SUCCEEDED \
        --max-wait-seconds 7200 \
        --query 'data.id' \
        --raw-output
    )"
  else
    build_run_id="$(
      oci --region "${oci_region}" devops build-run create \
        --build-pipeline-id "${pipeline_id}" \
        --display-name "${display_name}" \
        --query 'data.id' \
        --raw-output
    )"
  fi

  echo "${pipeline_name}: Build Run ${build_run_id}"
}

# Processa os argumentos da linha de comando.
parse_arguments() {
  while (($# > 0)); do
    case "$1" in
      --project-id)
        (($# >= 2)) || fail "--project-id requer um valor"
        project_id="$2"
        shift 2
        ;;

      --region)
        (($# >= 2)) || fail "--region requer um valor"
        oci_region="$2"
        shift 2
        ;;

      --services)
        (($# >= 2)) || fail "--services requer uma lista"
        services_csv="$2"
        shift 2
        ;;

      --wait)
        wait_for_completion=true
        shift
        ;;

      -h|--help)
        usage
        exit 0
        ;;

      *)
        fail "opção desconhecida: $1"
        ;;
    esac
  done
}

# Executa os pipelines em paralelo e consolida o resultado de cada processo.
run_parallel_pipelines() {
  local service
  local pipeline_name
  local log_file
  local status_file
  local pid
  local index
  local overall_status=0
  local -a selected_services=()
  local -a pipeline_names=()
  local -a process_ids=()

  if [[ -n "${services_csv}" ]]; then
    IFS=',' read -r -a selected_services <<<"${services_csv}"
  else
    selected_services=("${DEFAULT_SERVICES[@]}")
  fi

  ((${#selected_services[@]} > 0)) || fail "nenhum serviço foi informado"

  for service in "${selected_services[@]}"; do
    is_supported_service "${service}" || \
      fail "serviço sem Build Pipeline configurado: ${service}"
  done

  pipeline_names=("${selected_services[@]}" "${BOOTSTRAP_PIPELINE_NAME}")

  temporary_directory="$(mktemp -d "${TMPDIR:-/tmp}/ocipizza-pipelines.XXXXXX")"
  trap '[[ -z "${temporary_directory:-}" ]] || rm -rf -- "${temporary_directory}"' EXIT

  echo "Executando ${#pipeline_names[@]} pipeline(s) em paralelo na região ${oci_region}."

  for pipeline_name in "${pipeline_names[@]}"; do
    log_file="${temporary_directory}/${pipeline_name}.log"
    status_file="${temporary_directory}/${pipeline_name}.status"

    (
      if start_pipeline_run "${pipeline_name}" >"${log_file}" 2>&1; then
        echo 0 >"${status_file}"
      else
        echo 1 >"${status_file}"
      fi
    ) &
    process_ids+=("$!")
  done

  for index in "${!pipeline_names[@]}"; do
    pipeline_name="${pipeline_names[${index}]}"
    pid="${process_ids[${index}]}"
    wait "${pid}" || true

    cat "${temporary_directory}/${pipeline_name}.log"

    status_file="${temporary_directory}/${pipeline_name}.status"
    
    if [[ "$(<"${status_file}")" != 0 ]]; then
      overall_status=1
      echo "${pipeline_name}: falhou." >&2
    fi
  done

  return "${overall_status}"
}

# Executa o fluxo principal do script.
main() {
  parse_arguments "$@"
  require_command oci
  require_command jq
  [[ -n "${project_id}" ]] || fail "informe --project-id ou OCI_DEVOPS_PROJECT_ID"
  run_parallel_pipelines
}

main "$@"
