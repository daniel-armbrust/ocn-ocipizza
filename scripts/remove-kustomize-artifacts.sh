#!/usr/bin/env bash

# Remove somente os manifestos YAML publicados pelo Build Pipeline.

set -euo pipefail

# Configurações padrão do repositório de manifestos.
readonly DEFAULT_REGION="sa-saopaulo-1"

compartment_id="${OCI_DEVOPS_COMPARTMENT_ID:-}"
repository_id="${OCI_DEVOPS_MANIFEST_REPOSITORY_ID:-}"
oci_region="${OCI_DEVOPS_REGION:-${OCI_CLI_REGION:-${DEFAULT_REGION}}}"
artifact_version=""

# Exibe a forma de utilização do script.
usage() {
  cat <<'EOF'
  
 ██████╗  ██████╗██╗    ██████╗ ██╗███████╗███████╗ █████╗
██╔═══██╗██╔════╝██║    ██╔══██╗██║╚══███╔╝╚══███╔╝██╔══██╗
██║   ██║██║     ██║    ██████╔╝██║  ███╔╝   ███╔╝ ███████║
██║   ██║██║     ██║    ██╔═══╝ ██║ ███╔╝   ███╔╝  ██╔══██║
╚██████╔╝╚██████╗██║    ██║     ██║███████╗███████╗██║  ██║
 ╚═════╝  ╚═════╝╚═╝    ╚═╝     ╚═╝╚══════╝╚══════╝╚═╝  ╚═╝

   OCI Pizza - Remoção de manifestos Kustomize

Uso:
  scripts/remove-kustomize-artifacts.sh [opções]

Lista ou remove somente os artefatos YAML de manifestos Kustomize publicados
no repositório Generic do Artifact Registry.

Opções:
  --compartment-id <ocid>     OCID do compartment do repositório.
  --repository-id <ocid>      OCID do repositório Generic.
  --region <região>           Região do Artifact Registry. Padrão: sa-saopaulo-1.
  --version <versão>          Remove somente a versão informada.
  -h, --help                  Exibe esta ajuda.

Variáveis de ambiente:
  OCI_DEVOPS_COMPARTMENT_ID
  OCI_DEVOPS_MANIFEST_REPOSITORY_ID

EOF
}

# Interrompe a execução com uma mensagem padronizada.
fail() {
  echo "Erro: $*" >&2
  exit 1
}

# Verifica se um comando obrigatório está disponível.
require_command() {
  local command_name="$1"

  command -v "${command_name}" >/dev/null 2>&1 || \
    fail "comando obrigatório não encontrado: ${command_name}"
}

# Processa os argumentos da linha de comando.
parse_arguments() {
  while (($# > 0)); do
    case "$1" in
      --compartment-id)
        (($# >= 2)) || fail "--compartment-id requer um valor"
        compartment_id="$2"
        shift 2
        ;;

      --repository-id)
        (($# >= 2)) || fail "--repository-id requer um valor"
        repository_id="$2"
        shift 2
        ;;

      --region)
        (($# >= 2)) || fail "--region requer um valor"
        oci_region="$2"
        shift 2
        ;;

      --version)
        (($# >= 2)) || fail "--version requer um valor"
        artifact_version="$2"
        shift 2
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

# Lista os artefatos do repositório e mantém somente os caminhos de manifestos.
list_manifest_artifacts() {
  local artifacts_json="$1"

  jq -c --arg version "${artifact_version}" '
    .data
    | flatten[]
    | select(type == "object")
    | (."artifact-path" // .artifactPath // "") as $path
    | (.version // "") as $artifact_version
    | (."lifecycle-state" // .lifecycleState // "UNKNOWN") as $lifecycle_state
    | select($path | test("^([a-z0-9-]+-service/(homol|prod)/(gru|vcp)/manifest\\.yaml|ocipizza-pipeline/kubernetes/(homol|prod)/(gru|vcp)/manifest\\.yaml|ocipizza-pipeline/kubernetes/(homol|prod)/crd\\.yaml)$"))
    | select($version == "" or $artifact_version == $version)
    | {id, path: $path, version: $artifact_version, state: $lifecycle_state}
  ' <<<"${artifacts_json}"
}

# Remove um artefato Generic pelo OCID.
delete_artifact() {
  local artifact_id="$1"
  local artifact_path="$2"
  local version="$3"

  echo "Removendo ${artifact_path} (versão ${version:-sem versão})..."
  oci --region "${oci_region}" artifacts generic artifact delete \
    --artifact-id "${artifact_id}" \
    --force \
    --wait-for-state DELETED \
    --max-wait-seconds 1200 \
    >/dev/null
}

# Lista e remove somente os manifestos encontrados.
remove_manifests() {
  local artifacts_json
  local manifest_lines
  local artifact_id
  local artifact_path
  local version
  local lifecycle_state

  artifacts_json="$(
    oci --region "${oci_region}" artifacts generic artifact list \
      --compartment-id "${compartment_id}" \
      --repository-id "${repository_id}" \
      --all
  )"

  manifest_lines="$(list_manifest_artifacts "${artifacts_json}")"
  
  if [[ -z "${manifest_lines}" ]]; then
    echo "Nenhum manifesto YAML do pipeline foi encontrado."
    return 0
  fi

  while IFS= read -r manifest; do
    artifact_id="$(jq -er '.id' <<<"${manifest}")"
    artifact_path="$(jq -er '.path' <<<"${manifest}")"
    version="$(jq -r '.version' <<<"${manifest}")"
    lifecycle_state="$(jq -r '.state' <<<"${manifest}")"

    if [[ "${lifecycle_state}" != "AVAILABLE" ]]; then
      echo "Ignorando ${artifact_path} (versão ${version:-sem versão}, estado ${lifecycle_state})."
      continue
    fi

    delete_artifact "${artifact_id}" "${artifact_path}" "${version}"
  done <<<"${manifest_lines}"
}

# Executa o fluxo principal do script.
main() {
  parse_arguments "$@"
  require_command oci
  require_command jq
  [[ -n "${compartment_id}" ]] || fail "informe --compartment-id ou OCI_DEVOPS_COMPARTMENT_ID"
  [[ -n "${repository_id}" ]] || fail "informe --repository-id ou OCI_DEVOPS_MANIFEST_REPOSITORY_ID"
  remove_manifests
}

main "$@"
