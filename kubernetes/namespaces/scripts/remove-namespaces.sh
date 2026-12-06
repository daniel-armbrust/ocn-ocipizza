#!/usr/bin/env bash

# Remove o namespace de um ambiente nos clusters OKE de GRU e VCP.
# Esta operação é destrutiva e deve ser executada somente pela pipeline de cleanup.
set -euo pipefail

cat <<'EOF'
  ██████╗  ██████╗██╗    ██████╗ ██╗███████╗███████╗ █████╗
 ██╔═══██╗██╔════╝██║    ██╔══██╗██║╚══███╔╝╚══███╔╝██╔══██╗
 ██║   ██║██║     ██║    ██████╔╝██║  ███╔╝   ███╔╝ ███████║
 ██║   ██║██║     ██║    ██╔═══╝ ██║ ███╔╝   ███╔╝  ██╔══██║
 ╚██████╔╝╚██████╗██║    ██║     ██║███████╗███████╗██║  ██║
  ╚═════╝  ╚═════╝╚═╝    ╚═╝     ╚═╝╚══════╝╚══════╝╚═╝  ╚═╝

 OCI Pizza - Cleanup de namespaces Kubernetes
EOF

: "${NAMESPACE_ENVIRONMENT:?Defina NAMESPACE_ENVIRONMENT como prod ou homol}"
case "${NAMESPACE_ENVIRONMENT}" in
  prod|homol) ;;
  *)
    echo "Erro: ambiente inválido: ${NAMESPACE_ENVIRONMENT}. Use prod ou homol." >&2
    exit 1
    ;;
esac

WORKSPACE_DIR="${OCI_WORKSPACE_DIR:-/tmp}"
TOOLS_DIR="${WORKSPACE_DIR}/ocipizza-cleanup-tools"
KUBECONFIG_DIR="${WORKSPACE_DIR}/ocipizza-cleanup-kubeconfigs"
KUBECTL_VERSION="${KUBECTL_VERSION:-v1.31.4}"

mkdir -p -- "${TOOLS_DIR}" "${KUBECONFIG_DIR}"
trap 'rm -rf -- "${TOOLS_DIR}" "${KUBECONFIG_DIR}"' EXIT

install_kubectl() {
  if command -v kubectl >/dev/null 2>&1; then
    return
  fi

  if ! command -v curl >/dev/null 2>&1; then
    echo "Erro: kubectl não está instalado e curl não está disponível." >&2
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

remove_namespace() {
  local target="$1"
  local cluster_id REGION_NAME auth_mode kubeconfig namespace

  cluster_id="$(target_value "${target}" CLUSTER_ID)"
  
  case "${target%%_*}" in
    GRU) 
      REGION_NAME="sa-saopaulo-1" 
      ;;

    VCP) 
      REGION_NAME="sa-vinhedo-1" 
      ;;

    *) 
      echo "Destino regional inválido: ${target}" >&2; exit 1 
      ;;
  esac
  
  auth_mode="$(target_value "${target}" OCI_AUTH_MODE)"
  namespace="ocipizza-${NAMESPACE_ENVIRONMENT}"
  kubeconfig="${KUBECONFIG_DIR}/${target}"

  echo "Removendo o namespace ${namespace} do cluster ${target}..."
  oci ce cluster create-kubeconfig \
    --cluster-id "${cluster_id}" \
    --region "${REGION_NAME}" \
    --auth "${auth_mode}" \
    --kube-endpoint PRIVATE_ENDPOINT \
    --file "${kubeconfig}" \
    --token-version 2.0.0

  chmod 600 -- "${kubeconfig}"

  if ! KUBECONFIG="${kubeconfig}" kubectl get namespace "${namespace}" >/dev/null 2>&1; then
    echo "Namespace ${namespace} não existe no cluster ${target}; nada a remover."
    return
  fi

  if ! KUBECONFIG="${kubeconfig}" kubectl delete namespace "${namespace}" \
    --ignore-not-found \
    --wait=true \
    --timeout=30m; then
    
    echo "Erro: não foi possível concluir a exclusão do namespace ${namespace} no cluster ${target}." >&2
    
    echo "Verifique finalizers ou recursos em estado Terminating antes de executar o cleanup novamente." >&2
    
    KUBECONFIG="${kubeconfig}" kubectl get namespace "${namespace}" \
      -o jsonpath='{.status.phase}{"\n"}' >&2 || true
    
    exit 1
  fi

  if KUBECONFIG="${kubeconfig}" kubectl get namespace "${namespace}" >/dev/null 2>&1; then
    echo "Erro: o namespace ${namespace} ainda existe no cluster ${target} após a exclusão." >&2
    
    echo "Verifique finalizers ou recursos em estado Terminating antes de executar o cleanup novamente." >&2
    
    KUBECONFIG="${kubeconfig}" kubectl get namespace "${namespace}" \
      -o jsonpath='{.status.phase}{"\n"}' >&2 || true
    
    exit 1
  fi

  echo "Namespace ${namespace} removido do cluster ${target}."
}

install_kubectl

environment_upper="${NAMESPACE_ENVIRONMENT^^}"

for target in "GRU_${environment_upper}" "VCP_${environment_upper}"; do
  remove_namespace "${target}"
done

echo "Cleanup de namespaces ${NAMESPACE_ENVIRONMENT} concluído em GRU e VCP."
