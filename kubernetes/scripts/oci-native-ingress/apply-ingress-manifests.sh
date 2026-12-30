#!/usr/bin/env bash

# Renderiza e aplica os manifests do OCI Native Ingress em GRU e VCP.
set -euo pipefail

: "${OKE_INGRESS_ENVIRONMENT:?Defina OKE_INGRESS_ENVIRONMENT como prod ou homol}"
case "${OKE_INGRESS_ENVIRONMENT}" in
  prod|homol) 
    ;;

  *) 
    echo "Ambiente inválido: ${OKE_INGRESS_ENVIRONMENT}" >&2; exit 1 
    ;;
esac

# Quando habilitado, somente renderiza o manifesto para um artefato posterior.
# A aplicação no cluster ocorre no Deployment Pipeline, depois dos serviços.
RENDER_ONLY="${RENDER_ONLY:-false}"
APPLY_PARAMETERS_ONLY="${APPLY_PARAMETERS_ONLY:-false}"

# O recurso customizado é aplicado via kubectl durante o Build Pipeline. Ele
# nunca deve ser publicado no artefato validado pelo Deployment Pipeline.
EXCLUDE_PARAMETERS_FROM_OUTPUT="${EXCLUDE_PARAMETERS_FROM_OUTPUT:-true}"
OKE_INGRESS_TARGET="${OKE_INGRESS_TARGET:-}"

# O Build Spec fornece os parâmetros dos quatro destinos da pipeline. A
# política WAF é descoberta nesta etapa pelo nome regional.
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

# Localiza o OCID da política WAF regional pelo nome padronizado no OCI.
# A política não é recebida como parâmetro do pipeline, pois o trigger do OCI
# DevOps transmite todos os parâmetros quando BUILDRUN_HASH é necessário.
waf_policy_ocid() {
  local target="$1"
  local region_key="${target%%_*}"
  local compartment_id
  local auth_mode
  local region
  local policy_name
  local policy_id

  region_key="${region_key,,}"
  # A policy WAF é criada no compartment principal da aplicação pelo módulo
  # Terraform `waf`; ele pode ser diferente do compartment do Load Balancer.
  compartment_id="${COMPARTMENT_ID:-}"
  if [[ -z "${compartment_id}" ]]; then
    echo "Parâmetro obrigatório não informado: COMPARTMENT_ID" >&2
    exit 1
  fi
  auth_mode="$(target_value "${target}" OCI_AUTH_MODE)"

  case "${region_key}" in
    gru) 
      region="sa-saopaulo-1" 
      ;;

    vcp) 
      region="sa-vinhedo-1" 
      ;;

    *)
      echo "Região inválida para localizar a política WAF: ${region_key}." >&2
      exit 1
      ;;
  esac

  policy_name="ocipizza-waf-${region_key}"
  
  # Lista as policies da região sem filtros do OCI CLI. A seleção local evita
  # diferenças de sintaxe entre versões do CLI para campos com hífen.
  local policies_json
  policies_json="$(oci waf web-app-firewall-policy list \
    --compartment-id "${compartment_id}" \
    --region "${region}" \
    --auth "${auth_mode}" \
    --all \
    --output json)"

  # Retorna somente o OCID da policy com o nome esperado e estado ACTIVE.
  policy_id="$(python3 -c '
import json
import sys

expected_name = sys.argv[1]
payload = json.load(sys.stdin)
items = payload.get("data", {}).get("items", [])

for policy in items:
    if (
        policy.get("display-name") == expected_name
        and policy.get("lifecycle-state") == "ACTIVE"
    ):
        print(policy["id"])
        break
' "${policy_name}" <<<"${policies_json}")"

  if [[ -z "${policy_id}" || "${policy_id}" == "null" ]]; then
    echo "Política WAF ${policy_name} não encontrada na região ${region}." >&2
    exit 1
  fi

  printf '%s' "${policy_id}"
}

# Retorna o OCID do certificado gerado para o ambiente e a região do destino.
certificate_ocid() {
  local target="$1"

  case "${target}" in
    GRU_PROD) 
      printf '%s' "${CERTIFICATE_PROD_GRU_ID:-}" 
      ;;

    VCP_PROD) 
      printf '%s' "${CERTIFICATE_PROD_VCP_ID:-}" 
      ;;

    GRU_HOMOL) 
      printf '%s' "${CERTIFICATE_HOMOL_GRU_ID:-}" 
      ;;

    VCP_HOMOL) 
      printf '%s' "${CERTIFICATE_HOMOL_VCP_ID:-}" 
      ;;

    *) 
      echo "Destino de certificado inválido: ${target}" >&2; exit 1 
      ;;
  esac
}

# Renderiza e aplica o overlay do cluster já preparado.
apply_target() {
  local target="$1"
  local environment="${OKE_INGRESS_ENVIRONMENT}"
  local region_key="${target%%_*}"

  region_key="${region_key,,}"
  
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

  local overlay="${KUSTOMIZE_SOURCE}/overlays/${environment}/${region_key}"
  local manifest="${KUSTOMIZE_SOURCE}/${target}.yaml"

  if [[ "${RENDER_ONLY}" != "true" && -z "${KUBECONFIG:-}" ]]; then
    export KUBECONFIG="${KUBECONFIG_DIR}/${target}"
  fi

  export REGION_KEY="${region_key}"
  export KUBERNETES_NAMESPACE="${kubernetes_namespace}"
  export OCI_NATIVE_INGRESS_HOST="${ingress_host}"
  export OCI_NATIVE_INGRESS_CLASS_NAME="${ingress_class_name}"
  export OCI_NATIVE_INGRESS_CLASS_PARAMETERS_NAME="${ingress_class_parameters_name}"
  export OCI_NATIVE_INGRESS_POLICY="$(target_value "${target}" OCI_NATIVE_INGRESS_POLICY)"
  
  # Resolve a política regional pelo nome para não propagá-la ao Deployment
  # Pipeline como parâmetro adicional do trigger.
  export OCI_NATIVE_INGRESS_WAF_POLICY_OCID="$(waf_policy_ocid "${target}")"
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
  export OCI_NATIVE_INGRESS_CERTIFICATE_OCID="$(certificate_ocid "${target}")"

  if [[ -z "${OCI_NATIVE_INGRESS_CERTIFICATE_OCID}" ]]; then
    echo "OCID do certificado não informado para o destino ${target}." >&2
    exit 1
  fi

  for source_manifest in "${KUSTOMIZE_SOURCE}/overlays/${environment}/${REGION_KEY}"/ingress*.yaml; do
    envsubst '${OKE_INGRESS_ENVIRONMENT} ${REGION_KEY} ${KUBERNETES_NAMESPACE} ${OCI_NATIVE_INGRESS_HOST} ${OCI_NATIVE_INGRESS_CLASS_NAME} ${OCI_NATIVE_INGRESS_CLASS_PARAMETERS_NAME} ${OCI_NATIVE_INGRESS_POLICY} ${OCI_NATIVE_INGRESS_WAF_POLICY_OCID} ${OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT} ${OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT} ${OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS} ${OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS} ${OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES} ${OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS} ${OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS} ${OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID} ${OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID} ${OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID} ${OCI_NATIVE_INGRESS_CERTIFICATE_OCID}' \
      < "${source_manifest}" > "${source_manifest}.rendered"
    
    mv -- "${source_manifest}.rendered" "${source_manifest}"
  done

  kubectl kustomize "${overlay}" > "${manifest}"

  # O artefato deve carregar a policy WAF na IngressClass. Sem essa anotação,
  # o Deployment Pipeline cria o Load Balancer, mas não consegue associá-lo ao WAF.
  if ! awk '
    $0 ~ /kind:[[:space:]]*IngressClass[[:space:]]*$/ { in_class = 1 }
    in_class && $0 ~ /oci-native-ingress\.oraclecloud\.com\/waf-policy-ocid:/ {
      if ($0 !~ /:[[:space:]]*$/) found = 1
    }
    in_class && $0 ~ /^---[[:space:]]*$/ { in_class = 0 }
    END { exit found ? 0 : 1 }
  ' "${manifest}"; then
    echo "Erro: o manifesto ${target} não contém um OCID WAF na IngressClass." >&2
    exit 1
  fi
  
  if [[ "${RENDER_ONLY}" != "true" ]]; then
    if [[ "${APPLY_PARAMETERS_ONLY}" == "true" ]]; then
      # O OCI DevOps valida os tipos do manifesto antes de aplicá-lo. Como o
      # CRD acabou de ser registrado, aplique o recurso customizado diretamente
      # pelo kubectl e deixe os demais recursos para o Deployment Pipeline.
      local parameters_manifest="${manifest}.parameters"

      awk '
        BEGIN { RS = "---"; ORS = "---\n" }
        $0 ~ /kind:[[:space:]]*IngressClassParameters/ { print }
      ' "${manifest}" > "${parameters_manifest}"

      kubectl apply --filename "${parameters_manifest}"

      kubectl get ingressclassparameters "${ingress_class_parameters_name}" \
        --namespace "${kubernetes_namespace}" >/dev/null

      echo "IngressClassParameters aplicado no namespace ${kubernetes_namespace} (${target})."
    else
      # Remove o Ingress HTTP separado usado anteriormente. HTTP e HTTPS agora
      # são configurados no mesmo recurso para que o OCI Native Ingress
      # mantenha os dois listeners no mesmo Load Balancer.
      kubectl delete ingress "ocipizza-application-http-ingress-${environment}" \
        --namespace "${kubernetes_namespace}" \
        --ignore-not-found=true

      # Remove o nome anterior do Ingress antes de criar o recurso padronizado.
      kubectl delete ingress "ocipizza-application-ingress-${environment}" \
        --namespace "${kubernetes_namespace}" \
        --ignore-not-found=true

      # Remove o nome intermediário usado quando HTTP e HTTPS compartilhavam
      # um único recurso.
      kubectl delete ingress "ocipizza-ingress-${environment}" \
        --namespace "${kubernetes_namespace}" \
        --ignore-not-found=true

      kubectl apply --filename "${manifest}"

      # Confirma que os objetos essenciais foram criados com os nomes esperados.
      # Sem esta validação, o pipeline poderia terminar com o controlador ativo,
      # mas sem um Ingress associado a uma IngressClass existente.
      kubectl get ingressclass "${ingress_class_name}" >/dev/null

      kubectl get ingressclassparameters "${ingress_class_parameters_name}" \
        --namespace "${kubernetes_namespace}" >/dev/null

      kubectl get ingress "ocipizza-http-ingress-${environment}" \
        --namespace "${kubernetes_namespace}" >/dev/null

      kubectl get ingress "ocipizza-https-ingress-${environment}" \
        --namespace "${kubernetes_namespace}" >/dev/null

      echo "Ingress aplicado no namespace ${kubernetes_namespace} (${target})."
    fi
  else
    echo "Manifesto renderizado para ${target}: ${manifest}"
  fi
  
  if [[ -s "${OUTPUT_MANIFEST}" ]]; then
    printf '\n---\n' >> "${OUTPUT_MANIFEST}"
  fi
  
  if [[ "${EXCLUDE_PARAMETERS_FROM_OUTPUT}" == "true" ]]; then
    awk '
      BEGIN { RS = "---"; ORS = "---\n" }
      $0 !~ /kind:[[:space:]]*IngressClassParameters/ { print }
    ' "${manifest}" >> "${OUTPUT_MANIFEST}"

    if grep --quiet --extended-regexp \
      '^[[:space:]]*kind:[[:space:]]*IngressClassParameters[[:space:]]*$' \
      "${OUTPUT_MANIFEST}"; then
      echo "Erro: IngressClassParameters não pode ser publicado no artefato de deployment." >&2
      exit 1
    fi
  else
    cat "${manifest}" >> "${OUTPUT_MANIFEST}"
  fi
}

rm -rf -- "${KUSTOMIZE_SOURCE}"
mkdir -p -- "${KUSTOMIZE_SOURCE}"
cp -R "${SOURCE_DIR}/base" "${KUSTOMIZE_SOURCE}/base"
cp -R "${SOURCE_DIR}/overlays" "${KUSTOMIZE_SOURCE}/overlays"

install_kubectl

# Os steps anteriores do Build Spec já instalaram os controladores e geraram
# os kubeconfigs de GRU e VCP.
if [[ -n "${OKE_INGRESS_TARGET}" ]]; then
  targets=("${OKE_INGRESS_TARGET}")
else
  targets=("GRU_${OKE_INGRESS_ENVIRONMENT^^}" "VCP_${OKE_INGRESS_ENVIRONMENT^^}")
fi

for target in "${targets[@]}"; do
  if [[ "${RENDER_ONLY}" == "true" ]]; then
    OUTPUT_MANIFEST="${OCI_WORKSPACE_DIR}/oci-native-ingress-${target}.yaml"
    rm -f -- "${OUTPUT_MANIFEST}"
  fi
  
  apply_target "${target}"
done

if [[ "${RENDER_ONLY}" == "true" ]]; then
  echo "Manifests renderizados para ${OKE_INGRESS_ENVIRONMENT}: ${OUTPUT_MANIFEST}"
else
  echo "Manifests aplicados em GRU e VCP para ${OKE_INGRESS_ENVIRONMENT}: ${OUTPUT_MANIFEST}"
fi
