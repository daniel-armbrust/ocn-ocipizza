#!/usr/bin/env bash

# Cria o namespace de um ambiente nos clusters OKE de GRU e VCP.
set -euo pipefail

: "${NAMESPACE_ENVIRONMENT:?Defina NAMESPACE_ENVIRONMENT como prod ou homol}"
case "${NAMESPACE_ENVIRONMENT}" in
  prod|homol) 
    ;;

  *) echo "Ambiente inválido: ${NAMESPACE_ENVIRONMENT}" >&2; exit 1 
    ;;
esac

SOURCE_DIR="${OCI_PRIMARY_SOURCE_DIR}/kubernetes/ocipizza-services"
WORKSPACE_DIR="${OCI_WORKSPACE_DIR:-/tmp}"
KUBECONFIG_DIR="${WORKSPACE_DIR}/ocipizza-namespace-kubeconfigs"
TOOLS_DIR="${WORKSPACE_DIR}/ocipizza-namespace-tools"
KUBECTL_VERSION="${KUBECTL_VERSION:-v1.31.4}"

mkdir -p -- "${KUBECONFIG_DIR}"
mkdir -p -- "${TOOLS_DIR}"
trap 'rm -rf -- "${KUBECONFIG_DIR}" "${TOOLS_DIR}"' EXIT

install_kubectl() {
  if command -v kubectl >/dev/null 2>&1; then
    return
  fi

  if ! command -v curl >/dev/null 2>&1; then
    echo "Erro: kubectl não está instalado e curl não está disponível para instalá-lo." >&2
    exit 1
  fi

  echo "kubectl não encontrado; baixando ${KUBECTL_VERSION}..."
  curl --fail --location --silent --show-error \
    "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" \
    --output "${TOOLS_DIR}/kubectl"
  
  chmod 700 -- "${TOOLS_DIR}/kubectl"
  
  export PATH="${TOOLS_DIR}:${PATH}"
}

target_value() {
  local variable_name="OKE_INGRESS_${1}_${2}"

  if [[ -z "${!variable_name:-}" ]]; then
    echo "Parâmetro obrigatório não informado: ${variable_name}" >&2
    exit 1
  fi

  printf '%s' "${!variable_name}"
}

apply_namespace() {
  local target="$1"
  local environment REGION_KEY REGION_NAME cluster_id auth_mode kubeconfig manifest

  cluster_id="$(target_value "${target}" CLUSTER_ID)"
  REGION_KEY="${target%%_*}"
  REGION_KEY="${REGION_KEY,,}"
  case "${REGION_KEY}" in
    gru) REGION_NAME="sa-saopaulo-1" ;;
    vcp) REGION_NAME="sa-vinhedo-1" ;;
    *) echo "Destino regional inválido: ${target}" >&2; exit 1 ;;
  esac
  environment="${NAMESPACE_ENVIRONMENT}"
  auth_mode="$(target_value "${target}" OCI_AUTH_MODE)"
  kubeconfig="${KUBECONFIG_DIR}/${target}"
  manifest="${SOURCE_DIR}/overlays/${environment}/${REGION_KEY}/namespace.yaml"

  echo "Criando namespace de ${environment} no cluster ${target}..."
  oci ce cluster create-kubeconfig \
    --cluster-id "${cluster_id}" \
    --region "${REGION_NAME}" \
    --auth "${auth_mode}" \
    --kube-endpoint PRIVATE_ENDPOINT \
    --file "${kubeconfig}" \
    --token-version 2.0.0

  chmod 600 -- "${kubeconfig}"
  KUBECONFIG="${kubeconfig}" kubectl apply --filename "${manifest}"
}

install_kubectl

environment_upper="${NAMESPACE_ENVIRONMENT^^}"
for target in "GRU_${environment_upper}" "VCP_${environment_upper}"; do
  apply_namespace "${target}"
done

echo "Namespaces de ${NAMESPACE_ENVIRONMENT} criados ou confirmados em GRU e VCP."
