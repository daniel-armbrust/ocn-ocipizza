#!/usr/bin/env bash

# Cria o namespace de um ambiente nos clusters OKE de GRU e VCP.
set -euo pipefail

: "${NAMESPACE_ENVIRONMENT:?Defina NAMESPACE_ENVIRONMENT como prod ou homol}"
case "${NAMESPACE_ENVIRONMENT}" in
  prod|homol) ;;
  *) echo "Ambiente inválido: ${NAMESPACE_ENVIRONMENT}" >&2; exit 1 ;;
esac

SOURCE_DIR="${OCI_PRIMARY_SOURCE_DIR}/kubernetes"
WORKSPACE_DIR="${OCI_WORKSPACE_DIR:-/tmp}"
KUBECONFIG_DIR="${WORKSPACE_DIR}/ocipizza-namespace-kubeconfigs"

mkdir -p -- "${KUBECONFIG_DIR}"
trap 'rm -rf -- "${KUBECONFIG_DIR}"' EXIT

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
  local environment region_key cluster_id region auth_mode kubeconfig manifest

  cluster_id="$(target_value "${target}" CLUSTER_ID)"
  region="$(target_value "${target}" OCI_REGION)"
  environment="$(target_value "${target}" DEPLOYMENT_ENVIRONMENT)"
  region_key="$(target_value "${target}" REGION_KEY)"
  auth_mode="$(target_value "${target}" OCI_AUTH_MODE)"
  kubeconfig="${KUBECONFIG_DIR}/${target}"
  manifest="${SOURCE_DIR}/overlays/${environment}/${region_key}/namespace.yaml"

  echo "Criando namespace de ${environment} no cluster ${target}..."
  oci ce cluster create-kubeconfig \
    --cluster-id "${cluster_id}" \
    --region "${region}" \
    --auth "${auth_mode}" \
    --kube-endpoint PRIVATE_ENDPOINT \
    --file "${kubeconfig}" \
    --token-version 2.0.0

  chmod 600 -- "${kubeconfig}"
  KUBECONFIG="${kubeconfig}" kubectl apply --filename "${manifest}"
}

environment_upper="${NAMESPACE_ENVIRONMENT^^}"
for target in "GRU_${environment_upper}" "VCP_${environment_upper}"; do
  apply_namespace "${target}"
done

echo "Namespaces de ${NAMESPACE_ENVIRONMENT} criados ou confirmados em GRU e VCP."
