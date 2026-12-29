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
CERT_MANAGER_NAMESPACE="cert-manager"
CERT_MANAGER_MANIFEST="https://github.com/jetstack/cert-manager/releases/download/${CERT_MANAGER_VERSION}/cert-manager.yaml"
DELETE_TIMEOUT="${DELETE_TIMEOUT:-60s}"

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

# Confirma que o controlador está ativo antes de remover um Ingress.
ensure_controller_running() {
  local kubeconfig="$1"
  local target="$2"
  local running_pods

  running_pods="$(KUBECONFIG="${kubeconfig}" kubectl get pods \
    --namespace "${NATIVE_INGRESS_NAMESPACE}" \
    --selector='app.kubernetes.io/name=oci-native-ingress-controller' \
    --field-selector=status.phase=Running \
    --output=name 2>/dev/null || true)"

  if [[ -z "${running_pods}" ]]; then
    echo "Erro: o controlador OCI Native Ingress não está em execução no cluster ${target}." >&2
    echo "A remoção do Ingress foi interrompida para evitar um Load Balancer órfão." >&2
    return 1
  fi
}

# Remove o Ingress e apresenta diagnóstico quando o finalizer não termina.
delete_ingress() {
  local kubeconfig="$1"
  local target="$2"
  local application_namespace="$3"
  local ingress_name="$4"

  if ! KUBECONFIG="${kubeconfig}" kubectl get ingress "${ingress_name}" \
      --namespace "${application_namespace}" >/dev/null 2>&1; then
    echo "Ingress ${ingress_name} não existe no cluster ${target}."
    return 0
  fi

  ensure_controller_running "${kubeconfig}" "${target}"

  if KUBECONFIG="${kubeconfig}" kubectl delete ingress "${ingress_name}" \
      --namespace "${application_namespace}" \
      --wait=true \
      --timeout="${DELETE_TIMEOUT}"; then
    return 0
  fi

  # O recurso pode ser removido exatamente no momento em que o timeout do
  # kubectl é reportado. Nesse caso, a ausência do Ingress já confirma o
  # estado desejado e não há finalizer para diagnosticar ou remover.
  if ! KUBECONFIG="${kubeconfig}" kubectl get ingress "${ingress_name}" \
      --namespace "${application_namespace}" >/dev/null 2>&1; then
    echo "Ingress ${ingress_name} já foi removido do cluster ${target}."
    return 0
  fi

  local load_balancer_status

  load_balancer_status="$(KUBECONFIG="${kubeconfig}" kubectl get ingress "${ingress_name}" \
    --namespace "${application_namespace}" \
    --output=jsonpath='{range .status.loadBalancer.ingress[*]}{.ip}{.hostname}{end}' \
    2>/dev/null || true)"

  # Sem endereço no status, o controlador não chegou a provisionar um LB.
  # Nesse caso, o finalizer não protege nenhum recurso OCI e pode ser removido
  # para liberar um Ingress órfão que não consegue mais ser reconciliado.
  if [[ -z "${load_balancer_status}" ]]; then
    echo "Nenhum Load Balancer foi registrado; removendo o finalizer do Ingress órfão."
    if ! KUBECONFIG="${kubeconfig}" kubectl patch ingress "${ingress_name}" \
        --namespace "${application_namespace}" \
        --type=merge \
        --patch='{"metadata":{"finalizers":[]}}'; then
      # O controlador pode concluir a exclusão entre o get acima e o patch.
      if ! KUBECONFIG="${kubeconfig}" kubectl get ingress "${ingress_name}" \
          --namespace "${application_namespace}" >/dev/null 2>&1; then
        echo "Ingress ${ingress_name} já foi removido."
        return 0
      fi
      return 1
    fi

    if ! KUBECONFIG="${kubeconfig}" kubectl delete ingress "${ingress_name}" \
        --namespace "${application_namespace}" \
        --wait=true \
        --timeout="${DELETE_TIMEOUT}"; then
      # A exclusão pode terminar entre o patch e a segunda chamada.
      # Nesse caso, o estado desejado já foi alcançado.
      if ! KUBECONFIG="${kubeconfig}" kubectl get ingress "${ingress_name}" \
          --namespace "${application_namespace}" >/dev/null 2>&1; then
        echo "Ingress ${ingress_name} já foi removido."
        return 0
      fi
      return 1
    fi
    return 0
  fi

  echo "Erro: o Ingress ${ingress_name} não foi removido em ${DELETE_TIMEOUT}." >&2

  echo "Finalizers atuais:" >&2
  KUBECONFIG="${kubeconfig}" kubectl get ingress "${ingress_name}" \
    --namespace "${application_namespace}" \
    --output=jsonpath='{.metadata.finalizers}{"\n"}' >&2 || true

  echo "Descrição do Ingress:" >&2
  KUBECONFIG="${kubeconfig}" kubectl describe ingress "${ingress_name}" \
    --namespace "${application_namespace}" >&2 || true

  return 1
}

# Remove a associação da policy WAF antes de excluir a IngressClass e o Load Balancer.
detach_waf_policy() {
  local kubeconfig="$1"
  local target="$2"
  local ingress_class="$3"

  if ! KUBECONFIG="${kubeconfig}" kubectl get ingressclass "${ingress_class}" \
      >/dev/null 2>&1; then
    echo "IngressClass ${ingress_class} não existe no cluster ${target}; WAF já desassociado."
    return 0
  fi

  echo "Removendo a associação WAF da IngressClass ${ingress_class}..."
  KUBECONFIG="${kubeconfig}" kubectl annotate ingressclass "${ingress_class}" \
    'oci-native-ingress.oraclecloud.com/waf-policy-ocid-' \
    --overwrite
}

remove_controller() {
  local target="$1"
  local cluster_id REGION_NAME auth_mode kubeconfig application_namespace
  local ingress_name https_ingress_name ingress_class ingress_parameters other_environment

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
  ingress_name="ocipizza-http-ingress-${OKE_INGRESS_ENVIRONMENT}"
  https_ingress_name="ocipizza-https-ingress-${OKE_INGRESS_ENVIRONMENT}"
  ingress_class="ocipizza-native-ingress-${OKE_INGRESS_ENVIRONMENT}"
  ingress_parameters="ocipizza-ingress-parameters-${OKE_INGRESS_ENVIRONMENT}"

  echo "Removendo os recursos do Ingress ${OKE_INGRESS_ENVIRONMENT} do cluster ${target}..."

  # O Ingress precisa ser removido enquanto o controlador ainda está ativo;
  # essa reconciliação solicita a exclusão do Load Balancer no OCI.
  if KUBECONFIG="${kubeconfig}" kubectl get namespace "${application_namespace}" \
      >/dev/null 2>&1; then
    delete_ingress "${kubeconfig}" "${target}" \
      "${application_namespace}" "${ingress_name}"
    delete_ingress "${kubeconfig}" "${target}" \
      "${application_namespace}" "${https_ingress_name}"
  else
    echo "Namespace ${application_namespace} não existe no cluster ${target}; Ingress já removido."
  fi

  # Estes objetos foram aplicados pelo Kustomize, não pelo Helm; por isso não
  # são removidos automaticamente durante helm uninstall.
  if KUBECONFIG="${kubeconfig}" kubectl get ingressclass "${ingress_class}" \
      >/dev/null 2>&1; then
    detach_waf_policy "${kubeconfig}" "${target}" "${ingress_class}"

    KUBECONFIG="${kubeconfig}" kubectl delete ingressclass "${ingress_class}" \
      --wait=true \
      --timeout="${DELETE_TIMEOUT}"
  else
    echo "IngressClass ${ingress_class} não existe no cluster ${target}."
  fi

  if KUBECONFIG="${kubeconfig}" kubectl get ingressclassparameters "${ingress_parameters}" \
      --namespace "${application_namespace}" >/dev/null 2>&1; then
    KUBECONFIG="${kubeconfig}" kubectl delete ingressclassparameters "${ingress_parameters}" \
      --namespace "${application_namespace}" \
      --wait=true \
      --timeout="${DELETE_TIMEOUT}"
  else
    echo "IngressClassParameters ${ingress_parameters} não existe no cluster ${target}."
  fi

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
    --ignore-not-found \
    --wait=true \
    --timeout="${DELETE_TIMEOUT}"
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

  oci ce cluster create-kubeconfig \
    --cluster-id "${cluster_id}" \
    --region "${REGION_NAME}" \
    --auth "${auth_mode}" \
    --kube-endpoint PRIVATE_ENDPOINT \
    --file "${kubeconfig}" \
    --token-version 2.0.0

  chmod 600 -- "${kubeconfig}"

  if ! KUBECONFIG="${kubeconfig}" kubectl get namespace "${CERT_MANAGER_NAMESPACE}" \
      >/dev/null 2>&1; then
    echo "Namespace ${CERT_MANAGER_NAMESPACE} não existe no cluster ${target}; nada a remover."
    return
  fi

  echo "Removendo o cert-manager do cluster ${target}..."
  KUBECONFIG="${kubeconfig}" kubectl delete \
    --filename "${CERT_MANAGER_MANIFEST}" \
    --ignore-not-found=true \
    --wait=true \
    --timeout="${DELETE_TIMEOUT}"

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
