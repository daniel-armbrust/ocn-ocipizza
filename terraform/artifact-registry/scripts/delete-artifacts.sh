#!/usr/bin/env bash

set -euo pipefail

# Repositório e versão são argumentos posicionais; o compartment e a região
# seguem o padrão dos demais scripts de limpeza do Terraform.
REPOSITORY_ID="${1:-${OCI_DEVOPS_MANIFEST_REPOSITORY_ID:-}}"
ARTIFACT_VERSION="${2:-}"
OCI_COMPARTMENT_ID="${OCI_COMPARTMENT_ID:-${TF_VAR_compartment_id:-${COMPARTMENT_ID:-}}}"
OCI_REGION="${OCI_REGION:-${OCI_CLI_REGION:-sa-saopaulo-1}}"
OCI_OPTIONS=()

# Configura a região e os parâmetros opcionais de autenticação da OCI CLI.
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

# Verifica se um comando obrigatório está disponível.
require_command() {
  local command_name="$1"

  command -v "${command_name}" >/dev/null 2>&1 || \
    { echo "O comando ${command_name} é obrigatório." >&2; exit 1; }
}

# Lista os artefatos do repositório e mantém somente os caminhos de manifestos.
list_manifest_artifacts() {
  local artifacts_json="$1"

  jq -c --arg version "${ARTIFACT_VERSION}" '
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
  oci_cli artifacts generic artifact delete \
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
    oci_cli artifacts generic artifact list \
      --compartment-id "${OCI_COMPARTMENT_ID}" \
      --repository-id "${REPOSITORY_ID}" \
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
  require_command oci
  require_command jq
  : "${OCI_COMPARTMENT_ID:?Defina OCI_COMPARTMENT_ID ou TF_VAR_compartment_id.}"
  : "${REPOSITORY_ID:?Informe o OCID do repositório como primeiro argumento.}"
  configure_oci_cli
  remove_manifests
}

main "$@"
