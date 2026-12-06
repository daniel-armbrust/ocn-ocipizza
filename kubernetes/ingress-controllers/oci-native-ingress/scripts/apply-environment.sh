#!/usr/bin/env bash

# Instala e aplica o OCI Native Ingress Controller em GRU e VCP.
set -euo pipefail

: "${OKE_INGRESS_ENVIRONMENT:?Defina OKE_INGRESS_ENVIRONMENT como prod ou homol}"
case "${OKE_INGRESS_ENVIRONMENT}" in
  prod|homol) 
    ;;

  *) 
    echo "Ambiente inválido: ${OKE_INGRESS_ENVIRONMENT}" >&2; exit 1 
    ;;
esac

# O Build Spec fornece os parâmetros dos quatro destinos da pipeline.
SOURCE_DIR="${OCI_PRIMARY_SOURCE_DIR}/kubernetes/ingress-controllers/oci-native-ingress"
KUSTOMIZE_SOURCE="${OCI_WORKSPACE_DIR}/oci-native-ingress-kustomize"
OUTPUT_MANIFEST="${OCI_WORKSPACE_DIR}/oci-native-ingress-${OKE_INGRESS_ENVIRONMENT}.yaml"
KUBECONFIG_DIR="${OCI_WORKSPACE_DIR}/oci-native-ingress-kubeconfigs"
TOOLS_DIR="${OCI_WORKSPACE_DIR}/oci-native-ingress-apply-tools"
KUBECTL_VERSION="${KUBECTL_VERSION:-v1.31.4}"

mkdir -p -- "${KUBECONFIG_DIR}" "${TOOLS_DIR}"
trap 'rm -rf -- "${KUBECONFIG_DIR}" "${KUSTOMIZE_SOURCE}" "${TOOLS_DIR}"' EXIT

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

# Retorna um parâmetro do destino atual, por exemplo OKE_INGRESS_GRU_PROD_*.
target_value() {
  local target_prefix="OKE_INGRESS_${1}"
  local variable_name="${target_prefix}_${2}"

  if [[ -z "${!variable_name:-}" ]]; then
    echo "Parâmetro obrigatório não informado: ${variable_name}" >&2
    exit 1
  fi

  printf '%s' "${!variable_name}"
}

# Instala o controlador em um cluster e mantém seu kubeconfig separado.
install_target() {
  local target="$1"
  local cluster_id REGION_KEY REGION_NAME load_balancer_compartment_id load_balancer_subnet_id
  local oci_auth_mode native_ingress_auth_type kubeconfig reserved_public_address_id

  cluster_id="$(target_value "${target}" CLUSTER_ID)"
  REGION_KEY="${target%%_*}"
  REGION_KEY="${REGION_KEY,,}"
  
  case "${REGION_KEY}" in
    gru) 
      REGION_NAME="sa-saopaulo-1" 
      ;;

    vcp) 
      REGION_NAME="sa-vinhedo-1" 
      ;;

    *) 
      echo "Destino regional inválido: ${target}" >&2; exit 1 
      ;;
  esac
  
  load_balancer_compartment_id="$(target_value "${target}" OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID)"
  load_balancer_subnet_id="$(target_value "${target}" OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID)"
  oci_auth_mode="$(target_value "${target}" OCI_AUTH_MODE)"
  native_ingress_auth_type="$(target_value "${target}" OCI_NATIVE_INGRESS_AUTH_TYPE)"
  kubeconfig="${KUBECONFIG_DIR}/${target}"
  reserved_public_address_id="$(target_value "${target}" OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID)"

  echo "Instalando o OCI Native Ingress Controller em ${target}..."
  OKE_CLUSTER_ID="${cluster_id}" \
    OCI_REGION="${REGION_NAME}" \
    OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID="${load_balancer_compartment_id}" \
    OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID="${load_balancer_subnet_id}" \
    OCI_AUTH_MODE="${oci_auth_mode}" \
    OCI_NATIVE_INGRESS_AUTH_TYPE="${native_ingress_auth_type}" \
    KUBECONFIG="${kubeconfig}" \
    KEEP_KUBECONFIG=true \
    OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID="${reserved_public_address_id}" \
    bash "${SOURCE_DIR}/scripts/install-standalone.sh"
}

# Renderiza e aplica o overlay do cluster já preparado.
apply_target() {
  local target="$1"
  local environment="${OKE_INGRESS_ENVIRONMENT}"
  local REGION_KEY="${target%%_*}"

  REGION_KEY="${REGION_KEY,,}"
  
  local kubernetes_namespace="ocipizza-${environment}"
  local ingress_host
  
  # Cada cluster possui seu próprio conjunto de recursos. O sufixo do overlay
  # diferencia produção e homologação; a região não precisa fazer parte do
  # nome e não deve divergir do nome gerado pelo Kustomize.
  local ingress_class_name="ocipizza-native-ingress-${environment}"
  local ingress_class_parameters_name="ocipizza-ingress-parameters-${environment}"

  case "${environment}" in
    prod)
      ingress_host="www.ocipizza.com.br"
      ;;

    homol)
      ingress_host="homol.ocipizza.com.br"
      ;;
  esac

  local overlay="${KUSTOMIZE_SOURCE}/overlays/${environment}/${REGION_KEY}"
  local manifest="${KUSTOMIZE_SOURCE}/${target}.yaml"

  export KUBECONFIG="${KUBECONFIG_DIR}/${target}"
  export REGION_KEY
  export KUBERNETES_NAMESPACE="${kubernetes_namespace}"
  export OCI_NATIVE_INGRESS_HOST="${ingress_host}"
  export OCI_NATIVE_INGRESS_CLASS_NAME="${ingress_class_name}"
  export OCI_NATIVE_INGRESS_CLASS_PARAMETERS_NAME="${ingress_class_parameters_name}"
  export OCI_NATIVE_INGRESS_POLICY="$(target_value "${target}" OCI_NATIVE_INGRESS_POLICY)"
  export OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT="$(target_value "${target}" OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT)"
  export OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT="$(target_value "${target}" OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT)"
  export OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS="$(target_value "${target}" OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS)"
  export OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS="$(target_value "${target}" OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS)"
  export OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES="$(target_value "${target}" OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES)"
  export OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS="$(target_value "${target}" OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS)"
  export OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS="$(target_value "${target}" OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS)"
  export OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID="$(target_value "${target}" OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID)"
  export OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID="$(target_value "${target}" OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID)"
  export OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID="$(target_value "${target}" OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID)"

  for source_manifest in "${KUSTOMIZE_SOURCE}/overlays/${environment}/${REGION_KEY}"/ingress*.yaml; do
    envsubst '${OKE_INGRESS_ENVIRONMENT} ${REGION_KEY} ${KUBERNETES_NAMESPACE} ${OCI_NATIVE_INGRESS_HOST} ${OCI_NATIVE_INGRESS_CLASS_NAME} ${OCI_NATIVE_INGRESS_CLASS_PARAMETERS_NAME} ${OCI_NATIVE_INGRESS_POLICY} ${OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT} ${OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT} ${OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS} ${OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS} ${OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES} ${OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS} ${OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS} ${OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID} ${OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID} ${OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID}' \
      < "${source_manifest}" > "${source_manifest}.rendered"
    
    mv -- "${source_manifest}.rendered" "${source_manifest}"
  done

  kubectl kustomize "${overlay}" > "${manifest}"
  kubectl apply --filename "${manifest}"

  # Confirma que os objetos essenciais foram criados com os nomes esperados.
  # Sem esta validação, o pipeline poderia terminar com o controlador ativo,
  # mas sem um Ingress associado a uma IngressClass existente.
  kubectl get ingressclass "${ingress_class_name}" >/dev/null
  
  kubectl get ingressclassparameters "${ingress_class_parameters_name}" \
    --namespace "${kubernetes_namespace}" >/dev/null
  
  kubectl get ingress "ocipizza-application-ingress-${environment}" \
    --namespace "${kubernetes_namespace}" >/dev/null
  
  echo "Ingress aplicado no namespace ${kubernetes_namespace} (${target})."
  
  if [[ -s "${OUTPUT_MANIFEST}" ]]; then
    printf '\n---\n' >> "${OUTPUT_MANIFEST}"
  fi
  
  cat "${manifest}" >> "${OUTPUT_MANIFEST}"
}

rm -f -- "${OUTPUT_MANIFEST}"
rm -rf -- "${KUSTOMIZE_SOURCE}"
mkdir -p -- "${KUSTOMIZE_SOURCE}"
cp -R "${SOURCE_DIR}/base" "${KUSTOMIZE_SOURCE}/base"
cp -R "${SOURCE_DIR}/overlays" "${KUSTOMIZE_SOURCE}/overlays"

install_kubectl

# Cada Managed Build aplica primeiro GRU e depois VCP no mesmo ambiente.
for target in "GRU_${OKE_INGRESS_ENVIRONMENT^^}" "VCP_${OKE_INGRESS_ENVIRONMENT^^}"; do
  install_target "${target}"
done

for target in "GRU_${OKE_INGRESS_ENVIRONMENT^^}" "VCP_${OKE_INGRESS_ENVIRONMENT^^}"; do
  apply_target "${target}"
done

echo "Manifests aplicados em GRU e VCP para ${OKE_INGRESS_ENVIRONMENT}: ${OUTPUT_MANIFEST}"
