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

# Verifica se ainda existem recursos do outro ambiente.
has_remaining_ingress_resources() {
  local kubeconfig="$1"
  local environment="$2"
  local application_namespace="ocipizza-${environment}"

  KUBECONFIG="${kubeconfig}" kubectl get ingressclass \
    "ocipizza-native-ingress-${environment}" >/dev/null 2>&1 || \
  KUBECONFIG="${kubeconfig}" kubectl get ingressclassparameters \
    "ocipizza-ingress-parameters-${environment}" \
    --namespace "${application_namespace}" >/dev/null 2>&1
}

# Remove um Load Balancer órfão identificado pelos parâmetros do Ingress.
remove_load_balancer() {
  local region_name="$1"
  local compartment_id="$2"
  local load_balancer_name="$3"
  local load_balancer_id

  if [[ -z "${compartment_id}" || -z "${load_balancer_name}" ]]; then
    return
  fi

  load_balancer_id="$(oci lb load-balancer list \
    --compartment-id "${compartment_id}" \
    --region "${region_name}" \
    --all \
    --query "data[?\"display-name\"=='${load_balancer_name}'].id | [0]" \
    --raw-output 2>/dev/null || true)"

  if [[ -z "${load_balancer_id}" || "${load_balancer_id}" == "null" ]]; then
    echo "Load Balancer ${load_balancer_name} não encontrado em ${region_name}."
    return
  fi

  echo "Removendo o Load Balancer ${load_balancer_name}..."
  oci lb load-balancer delete \
    --load-balancer-id "${load_balancer_id}" \
    --force \
    --wait-for-state TERMINATED
}

remove_controller() {
  local target="$1"
  local cluster_id REGION_NAME auth_mode kubeconfig application_namespace
  local ingress_name ingress_class ingress_parameters other_environment
  local load_balancer_name load_balancer_compartment_id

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

  application_namespace="ocipizza-${OKE_INGRESS_ENVIRONMENT}"
  ingress_name="ocipizza-application-ingress-${OKE_INGRESS_ENVIRONMENT}"
  ingress_class="ocipizza-native-ingress-${OKE_INGRESS_ENVIRONMENT}"
  ingress_parameters="ocipizza-ingress-parameters-${OKE_INGRESS_ENVIRONMENT}"
 
  load_balancer_name="$(KUBECONFIG="${kubeconfig}" kubectl get ingressclassparameters \
    "${ingress_parameters}" \
    --namespace "${application_namespace}" \
    --output=jsonpath='{.spec.loadBalancerName}' 2>/dev/null || true)"
 
  load_balancer_compartment_id="$(KUBECONFIG="${kubeconfig}" kubectl get ingressclassparameters \
    "${ingress_parameters}" \
    --namespace "${application_namespace}" \
    --output=jsonpath='{.spec.compartmentId}' 2>/dev/null || true)"

  echo "Removendo os recursos do Ingress ${OKE_INGRESS_ENVIRONMENT} do cluster ${target}..."

  # O Ingress precisa ser removido enquanto o controlador ainda está ativo;
  # essa reconciliação solicita a exclusão do Load Balancer no OCI.
  if KUBECONFIG="${kubeconfig}" kubectl get namespace "${application_namespace}" \
      >/dev/null 2>&1; then
    KUBECONFIG="${kubeconfig}" kubectl delete ingress "${ingress_name}" \
      --namespace "${application_namespace}" \
      --ignore-not-found=true \
      --wait=true \
      --timeout=30m
  else
    echo "Namespace ${application_namespace} não existe no cluster ${target}; Ingress já removido."
  fi

  # Estes objetos são cluster-scoped e foram aplicados pelo Kustomize, não pelo
  # Helm; por isso não são removidos automaticamente durante helm uninstall.
  KUBECONFIG="${kubeconfig}" kubectl delete ingressclass "${ingress_class}" \
    --ignore-not-found=true \
    --wait=true \
    --timeout=10m

  KUBECONFIG="${kubeconfig}" kubectl delete ingressclassparameters "${ingress_parameters}" \
    --namespace "${application_namespace}" \
    --ignore-not-found=true \
    --wait=true \
    --timeout=10m

  # O controlador normalmente remove o LB ao excluir o Ingress. Esta chamada
  # cobre também LBs órfãos deixados por execuções interrompidas anteriormente.
  remove_load_balancer "${REGION_NAME}" \
    "${load_balancer_compartment_id}" \
    "${load_balancer_name}"

  other_environment="prod"

  if [[ "${OKE_INGRESS_ENVIRONMENT}" == "prod" ]]; then
    other_environment="homol"
  fi

  # Mantém o controlador instalado enquanto ainda houver outro ambiente para
  # reconciliar no mesmo cluster. A segunda execução fará a desinstalação.
  if has_remaining_ingress_resources "${kubeconfig}" "${other_environment}"; then
    echo "O controlador ${target} será mantido enquanto o ambiente ${other_environment} existir."
    return
  fi

  if ! KUBECONFIG="${kubeconfig}" kubectl get namespace "${NATIVE_INGRESS_NAMESPACE}" >/dev/null 2>&1; then
    echo "Namespace técnico não existe no cluster ${target}; nada mais a remover."
    return
  fi

  echo "Removendo o OCI Native Ingress Controller do cluster ${target}..."
  
  KUBECONFIG="${kubeconfig}" helm uninstall "${RELEASE_NAME}" \
    --namespace "${NATIVE_INGRESS_NAMESPACE}" \
    --ignore-not-found

  KUBECONFIG="${kubeconfig}" kubectl delete namespace "${NATIVE_INGRESS_NAMESPACE}" \
    --ignore-not-found
}

remove_cert_manager() {
  local target="$1"
  local cluster_id REGION_NAME auth_mode kubeconfig other_environment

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
  other_environment="prod"
  
  if [[ "${OKE_INGRESS_ENVIRONMENT}" == "prod" ]]; then
    other_environment="homol"
  fi

  if has_remaining_ingress_resources "${kubeconfig}" "${other_environment}"; then
    echo "Mantendo o cert-manager no cluster ${target} enquanto o ambiente ${other_environment} existir."
    return
  fi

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
