#!/usr/bin/env bash

# Remove o OCI Native Ingress Controller de um ambiente nos clusters GRU e VCP.
# Esta operação é destrutiva e deve ser executada somente pela pipeline de cleanup.
set -euo pipefail

cat <<'EOF'
  ██████╗  ██████╗██╗    ██████╗ ██╗███████╗███████╗ █████╗
 ██╔═══██╗██╔════╝██║    ██╔══██╗██║╚══███╔╝╚══███╔╝██╔══██╗
 ██║   ██║██║     ██║    ██████╔╝██║  ███╔╝   ███╔╝ ███████║
 ██║   ██║██║     ██║    ██╔═══╝ ██║ ███╔╝   ███╔╝  ██╔══██║
 ╚██████╔╝╚██████╗██║    ██║     ██║███████╗███████╗██║  ██║
  ╚═════╝  ╚═════╝╚═╝    ╚═╝     ╚═╝╚══════╝╚══════╝╚═╝  ╚═╝

 OCI Pizza - Cleanup do OCI Native Ingress Controller
EOF

: "${OKE_INGRESS_ENVIRONMENT:?Defina OKE_INGRESS_ENVIRONMENT como prod ou homol}"
case "${OKE_INGRESS_ENVIRONMENT}" in
  prod|homol) 
  ;;
  
  *)
    echo "Erro: ambiente inválido: ${OKE_INGRESS_ENVIRONMENT}. Use prod ou homol." >&2
    exit 1
    ;;
esac

WORKSPACE_DIR="${OCI_WORKSPACE_DIR:-/tmp}"
TOOLS_DIR="${WORKSPACE_DIR}/ocipizza-ingress-cleanup-tools"
KUBECONFIG_DIR="${WORKSPACE_DIR}/ocipizza-ingress-cleanup-kubeconfigs"
KUBECTL_VERSION="${KUBECTL_VERSION:-v1.31.4}"
RELEASE_NAME="${RELEASE_NAME:-oci-native-ingress-controller}"
NATIVE_INGRESS_NAMESPACE="${NATIVE_INGRESS_NAMESPACE:-native-ingress-controller-system}"
CERT_MANAGER_VERSION="${CERT_MANAGER_VERSION:-v1.17.2}"
CERT_MANAGER_MANIFEST="https://github.com/jetstack/cert-manager/releases/download/${CERT_MANAGER_VERSION}/cert-manager.yaml"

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

remove_controller() {
  local target="$1"
  local cluster_id REGION_NAME auth_mode kubeconfig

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
  kubeconfig="${KUBECONFIG_DIR}/${target}"

  echo "Removendo o OCI Native Ingress Controller do cluster ${target}..."
  oci ce cluster create-kubeconfig \
    --cluster-id "${cluster_id}" \
    --region "${REGION_NAME}" \
    --auth "${auth_mode}" \
    --kube-endpoint PRIVATE_ENDPOINT \
    --file "${kubeconfig}" \
    --token-version 2.0.0

  chmod 600 -- "${kubeconfig}"

  if ! KUBECONFIG="${kubeconfig}" kubectl get namespace "${NATIVE_INGRESS_NAMESPACE}" >/dev/null 2>&1; then
    echo "Namespace técnico não existe no cluster ${target}; nada a remover."
    return
  fi

  KUBECONFIG="${kubeconfig}" helm uninstall "${RELEASE_NAME}" \
    --namespace "${NATIVE_INGRESS_NAMESPACE}" \
    --ignore-not-found

  KUBECONFIG="${kubeconfig}" kubectl delete namespace "${NATIVE_INGRESS_NAMESPACE}" \
    --ignore-not-found
}

remove_cert_manager() {
  local target="$1"
  local cluster_id REGION_NAME auth_mode kubeconfig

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
  kubeconfig="${KUBECONFIG_DIR}/${target}"

  echo "Removendo o cert-manager do cluster ${target}..."
  oci ce cluster create-kubeconfig \
    --cluster-id "${cluster_id}" \
    --region "${REGION_NAME}" \
    --auth "${auth_mode}" \
    --kube-endpoint PRIVATE_ENDPOINT \
    --file "${kubeconfig}" \
    --token-version 2.0.0

  chmod 600 -- "${kubeconfig}"

  KUBECONFIG="${kubeconfig}" kubectl delete \
    --filename "${CERT_MANAGER_MANIFEST}" \
    --ignore-not-found=true \
    --wait=true \
    --timeout=10m

  echo "cert-manager removido do cluster ${target}."
}

install_kubectl

if ! command -v helm >/dev/null 2>&1; then
  echo "Erro: o comando 'helm' não está instalado ou não está no PATH." >&2
  exit 1
fi

environment_upper="${OKE_INGRESS_ENVIRONMENT^^}"
for target in "GRU_${environment_upper}" "VCP_${environment_upper}"; do
  remove_controller "${target}"
done

# O cert-manager é instalado pelo pipeline do OCI Native Ingress. A remoção
# pelo manifesto oficial também exclui seus CRDs, RBAC e webhooks cluster-scoped.
for target in "GRU_${environment_upper}" "VCP_${environment_upper}"; do
  remove_cert_manager "${target}"
done

echo "Cleanup do OCI Native Ingress Controller concluído em GRU e VCP para ${OKE_INGRESS_ENVIRONMENT}."
