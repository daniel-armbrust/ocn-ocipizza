#!/usr/bin/env bash

# Instala o OCI Native Ingress Controller pelo chart oficial, sem utilizar o
# add-on gerenciado do OKE. Os recursos de Ingress da aplicação são aplicados
# separadamente pelos build specs de produção e homologação após a instalação
# do controlador.

# A implementação segue a documentação oficial da Oracle:
# https://docs.oracle.com/en-us/iaas/Content/ContEng/Tasks/contengsettingupnativeingresscontroller-configuring.htm

set -euo pipefail

# Variáveis globais

OCI_NATIVE_INGRESS_REPOSITORY="${OCI_NATIVE_INGRESS_REPOSITORY:-https://github.com/oracle/oci-native-ingress-controller.git}"
CERT_MANAGER_VERSION="${CERT_MANAGER_VERSION:-v1.17.2}"
CERT_MANAGER_NAMESPACE="cert-manager"
CERT_MANAGER_MANIFEST="https://github.com/jetstack/cert-manager/releases/download/${CERT_MANAGER_VERSION}/cert-manager.yaml"
CERT_MANAGER_CA_TIMEOUT="180"
CERT_MANAGER_CA_POLL_INTERVAL="5"
NATIVE_INGRESS_NAMESPACE="${NATIVE_INGRESS_NAMESPACE:-native-ingress-controller-system}"
RELEASE_NAME="${RELEASE_NAME:-oci-native-ingress-controller}"
HELM_RELEASE_NAMESPACE="${NATIVE_INGRESS_NAMESPACE}"
REPLICA_COUNT="${REPLICA_COUNT:-2}"
CONTROLLER_TIMEOUT="${CONTROLLER_TIMEOUT:-15m}"
OCI_AUTH_MODE="${OCI_AUTH_MODE:-resource_principal}"
OCI_NATIVE_INGRESS_AUTH_TYPE="${OCI_NATIVE_INGRESS_AUTH_TYPE:-instance}"
OKE_CLUSTER_ID="${OKE_CLUSTER_ID:-}"
OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID="${OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID:-}"
OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID="${OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID:-}"
OCI_REGION="${OCI_REGION:-}"
WORKSPACE_DIR="${OCI_WORKSPACE_DIR:-${TMPDIR:-/tmp}}"
TOOLS_DIR="${WORKSPACE_DIR}/oci-native-ingress-tools"
KUBECTL_VERSION="${KUBECTL_VERSION:-v1.31.4}"
INGRESS_CLASS_PARAMETERS_CRD="ingressclassparameters.ingress.oraclecloud.com"
CRD_OUTPUT_PATH="${CRD_OUTPUT_PATH:-}"
KUBECONFIG_WAS_PROVIDED="false"

if [[ -n "${KUBECONFIG:-}" ]]; then
  KUBECONFIG_WAS_PROVIDED="true"
else
  KUBECONFIG="${WORKSPACE_DIR}/oci-native-ingress-kubeconfig"
fi

KEEP_KUBECONFIG="${KEEP_KUBECONFIG:-false}"
TEMP_DIR=""
REPOSITORY_DIR=""

# Exibe a ajuda e as variáveis esperadas pelo instalador.
usage() {
  cat <<'EOF'
 ██████╗  ██████╗██╗    ██████╗ ██╗███████╗███████╗ █████╗
██╔═══██╗██╔════╝██║    ██╔══██╗██║╚══███╔╝╚══███╔╝██╔══██╗
██║   ██║██║     ██║    ██████╔╝██║  ███╔╝   ███╔╝ ███████║
██║   ██║██║     ██║    ██╔═══╝ ██║ ███╔╝   ███╔╝  ██╔══██║
╚██████╔╝╚██████╗██║    ██║     ██║███████╗███████╗██║  ██║
 ╚═════╝  ╚═════╝╚═╝    ╚═╝     ╚═╝╚══════╝╚══════╝╚═╝  ╚═╝

   OCI Pizza - OCI Native Ingress Controller

Uso: deploy-standalone.sh [--help]

Instala o OCI Native Ingress Controller via Helm e não aplica os Ingress da
aplicação. Essa segunda etapa é executada pelos build specs da pipeline.

Variáveis obrigatórias:
  OKE_CLUSTER_ID
  OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID
  OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID
  OCI_REGION

Variáveis opcionais:
  OCI_AUTH_MODE                  resource_principal (padrão), instance_principal ou config_file
  OCI_NATIVE_INGRESS_AUTH_TYPE   instance (padrão) ou user
  CERT_MANAGER_VERSION           v1.17.2 (padrão)
  NATIVE_INGRESS_NAMESPACE       native-ingress-controller-system (padrão)
  REPLICA_COUNT                  2 (padrão)

EOF
}

# Remove o clone temporário e o kubeconfig gerado pelo script.
cleanup() {
  if [[ -n "${TEMP_DIR}" && -d "${TEMP_DIR}" ]]; then
    rm -rf -- "${TEMP_DIR}"
  fi

  if [[ -d "${TOOLS_DIR}" ]]; then
    rm -rf -- "${TOOLS_DIR}"
  fi

  if [[ "${KEEP_KUBECONFIG}" != "true" && "${KUBECONFIG_WAS_PROVIDED}" == "false" && -f "${KUBECONFIG}" ]]; then
    rm -f -- "${KUBECONFIG}"
  fi
}

# Disponibiliza o kubectl quando a imagem do Managed Build não o inclui.
install_kubectl() {
  if command -v kubectl >/dev/null 2>&1; then
    return
  fi

  if ! command -v curl >/dev/null 2>&1; then
    echo "Erro: kubectl não está instalado e curl não está disponível para instalá-lo." >&2
    exit 1
  fi

  mkdir -p -- "${TOOLS_DIR}"
  echo "kubectl não encontrado; baixando ${KUBECTL_VERSION}..."
  
  curl --fail --location --silent --show-error \
    "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" \
    --output "${TOOLS_DIR}/kubectl"
  
  chmod 700 -- "${TOOLS_DIR}/kubectl"
  
  export PATH="${TOOLS_DIR}:${PATH}"
}

# Verifica as ferramentas necessárias para a instalação e o acesso ao cluster.
check_dependencies() {
  local command_name

  install_kubectl

  for command_name in oci helm git kubectl; do
    if ! command -v "${command_name}" >/dev/null 2>&1; then
      echo "Erro: o comando '${command_name}' não está instalado ou não está no PATH." >&2
      exit 1
    fi
  done
}

# Valida os parâmetros do cluster e os valores aceitos pelo chart.
validate_configuration() {
  local variable_name
  local missing=0

  for variable_name in \
    OKE_CLUSTER_ID \
    OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID \
    OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID \
    OCI_REGION; do
    
    if [[ -z "${!variable_name}" ]]; then
      echo "Erro: a variável ${variable_name} deve ser definida." >&2
      missing=1
    fi
  done

  if [[ "${missing}" -ne 0 ]]; then
    usage >&2
    exit 1
  fi

  case "${OCI_AUTH_MODE}" in
    resource_principal|instance_principal|config_file)
      ;;

    *)
      echo "Erro: OCI_AUTH_MODE deve ser resource_principal, instance_principal ou config_file." >&2
      exit 1
      ;;

  esac

  case "${OCI_NATIVE_INGRESS_AUTH_TYPE}" in
    instance|user)
      ;;

    *)
      echo "Erro: OCI_NATIVE_INGRESS_AUTH_TYPE deve ser instance ou user." >&2
      exit 1
      ;;

  esac
}

# Obtém um kubeconfig temporário usando a autenticação do OCI DevOps.
configure_kubeconfig() {
  mkdir -p -- "${WORKSPACE_DIR}"

  echo "Obtendo kubeconfig do cluster OKE em ${OCI_REGION}..."
  
  oci ce cluster create-kubeconfig \
    --cluster-id "${OKE_CLUSTER_ID}" \
    --region "${OCI_REGION}" \
    --auth "${OCI_AUTH_MODE}" \
    --kube-endpoint PRIVATE_ENDPOINT \
    --file "${KUBECONFIG}" \
    --token-version 2.0.0

  chmod 600 -- "${KUBECONFIG}"
  export KUBECONFIG
}

# Instala o cert-manager e aguarda os deployments necessários ao controlador.
install_cert_manager() {
  echo "Instalando o Cert-Manager ${CERT_MANAGER_VERSION}..."
  # O cert-manager pode já existir após uma execução anterior. A aplicação
  # server-side torna a instalação idempotente mesmo para CRDs sem a anotação
  # kubectl.kubernetes.io/last-applied-configuration.
  kubectl apply \
    --server-side \
    --force-conflicts \
    --filename "${CERT_MANAGER_MANIFEST}"

  for deployment_name in cert-manager cert-manager-cainjector cert-manager-webhook; do
    kubectl rollout status \
      "deployment/${deployment_name}" \
      --namespace "${CERT_MANAGER_NAMESPACE}" \
      --timeout "${CONTROLLER_TIMEOUT}"
  done

  wait_for_cert_manager_ca
}

# Aguarda o cainjector publicar a CA usada pelo webhook do Cert-Manager.
wait_for_cert_manager_ca() {
  local elapsed=0
  local ca_bundle

  echo "Aguardando a CA do webhook do Cert-Manager..."

  while (( elapsed < CERT_MANAGER_CA_TIMEOUT )); do
    ca_bundle="$(kubectl get validatingwebhookconfiguration cert-manager-webhook \
      --output=jsonpath='{.webhooks[0].clientConfig.caBundle}' 2>/dev/null || true)"

    if [[ -n "${ca_bundle}" ]]; then
      return 0
    fi

    sleep "${CERT_MANAGER_CA_POLL_INTERVAL}"
    ((elapsed += CERT_MANAGER_CA_POLL_INTERVAL))
  done

  echo "Erro: tempo limite aguardando a CA do webhook do Cert-Manager." >&2
  exit 1
}

# Clona o repositório oficial em um diretório temporário.
clone_repository() {
  TEMP_DIR="$(mktemp -d)"
  REPOSITORY_DIR="${TEMP_DIR}/oci-native-ingress-controller"

  echo "Clonando o repositório oficial do OCI Native Ingress Controller..."
  git clone --depth 1 "${OCI_NATIVE_INGRESS_REPOSITORY}" "${REPOSITORY_DIR}"

  if [[ ! -f "${REPOSITORY_DIR}/helm/oci-native-ingress-controller/values.yaml" ]]; then
    echo "Erro: chart do OCI Native Ingress Controller não foi encontrado." >&2
    exit 1
  fi
}

# Instala ou atualiza o chart com os parâmetros da rede e do cluster OKE.
install_controller() {
  local chart_path="${REPOSITORY_DIR}/helm/oci-native-ingress-controller"
  local crd_manifest="${chart_path}/crds/ingress.oraclecloud.com_ingressclassparameters.yaml"
  local existing_release_namespace

  # O namespace pode ter sido criado pelo pipeline de namespaces. O chart
  # oficial verifica sua existência antes de renderizar o recurso Namespace.
  kubectl create namespace "${NATIVE_INGRESS_NAMESPACE}" \
    --dry-run=client \
    --output yaml | kubectl apply --filename - >/dev/null

  # Aplica explicitamente o CRD antes do Helm para que a API esteja registrada
  # antes de qualquer Deployment Pipeline tentar aplicar seus objetos.
  if [[ ! -f "${crd_manifest}" ]]; then
    echo "Erro: manifesto do CRD não encontrado: ${crd_manifest}" >&2
    return 1
  fi

  kubectl apply \
    --server-side \
    --force-conflicts \
    --filename "${crd_manifest}"

  kubectl wait \
    --for=condition=Established \
    "crd/${INGRESS_CLASS_PARAMETERS_CRD}" \
    --timeout=180s

  # Publica o CRD como artefato separado quando o pipeline precisar aplicá-lo
  # novamente antes de validar os manifests Ingress.
  if [[ -n "${CRD_OUTPUT_PATH}" ]]; then
    mkdir -p -- "$(dirname -- "${CRD_OUTPUT_PATH}")"
    cp -- "${crd_manifest}" "${CRD_OUTPUT_PATH}"
  fi

  # Reutiliza um release existente mesmo que ele tenha sido criado em outro
  # namespace durante uma execução anterior do bootstrap. A busca pelo nome
  # da release evita depender da posição de linhas da tabela do Helm.
  existing_release_namespace="$(helm list \
    --all-namespaces \
    --all \
    --filter "^${RELEASE_NAME}$" \
    --output table 2>/dev/null \
    | awk -v release_name="${RELEASE_NAME}" '$1 == release_name { print $2; exit }')"

  if [[ -n "${existing_release_namespace}" ]]; then
    HELM_RELEASE_NAMESPACE="${existing_release_namespace}"
    echo "Release Helm existente encontrado no namespace ${HELM_RELEASE_NAMESPACE}; reutilizando-o."
  fi

  # Releases interrompidos podem ficar nos estados FAILED ou PENDING_* e
  # impedir uma nova instalação. Remova somente o release deste controlador.
  local helm_status
  
  helm_status="$(helm status "${RELEASE_NAME}" \
    --namespace "${HELM_RELEASE_NAMESPACE}" \
    --output json 2>/dev/null || true)"

  if [[ -n "${helm_status}" ]]; then
    if grep --quiet --extended-regexp '"status"[[:space:]]*:[[:space:]]*"(failed|pending-[^"]+)"' \
      <<< "${helm_status}"; then
      echo "Removendo o release Helm interrompido anteriormente..."
      helm uninstall "${RELEASE_NAME}" \
        --namespace "${HELM_RELEASE_NAMESPACE}" \
        --wait \
        --timeout "${CONTROLLER_TIMEOUT}"
    fi
  fi

  echo "Instalando o OCI Native Ingress Controller via Helm..."
  local helm_output
  local helm_status
  local attempt

  local helm_arguments=(
    upgrade --install "${RELEASE_NAME}" "${chart_path}"
    --namespace "${HELM_RELEASE_NAMESPACE}"
    --set-string "deploymentNamespace=${NATIVE_INGRESS_NAMESPACE}"
    --set-string "compartment_id=${OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID}"
    --set-string "subnet_id=${OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID}"
    --set-string "cluster_id=${OKE_CLUSTER_ID}"
    --set-string "region=${OCI_REGION}"
    --set-string "authType=${OCI_NATIVE_INGRESS_AUTH_TYPE}"
    --set "replicaCount=${REPLICA_COUNT}"
  )

  # Uma execução anterior ou uma nova tentativa do Managed Build pode chegar
  # ao mesmo cluster enquanto o Helm ainda registra a instalação. Nessa
  # situação, repetir upgrade --install transforma a corrida em uma atualização
  # idempotente, sem remover um release saudável.
  for attempt in {1..12}; do
    if helm_output="$(helm "${helm_arguments[@]}" 2>&1)"; then
      printf '%s\n' "${helm_output}"
      return 0
    fi

    helm_status=$?
    printf '%s\n' "${helm_output}" >&2

    if grep --quiet --ignore-case --extended-regexp \
      'release: already exists|another operation \(install/upgrade/rollback\) is in progress' \
      <<< "${helm_output}"; then
      if (( attempt < 12 )); then
        echo "Operação Helm concorrente detectada; aguardando para tentar novamente (${attempt}/12)..." >&2
        sleep 10
        continue
      fi
    fi

    return "${helm_status}"
  done

  echo "Erro: não foi possível concluir a instalação do release Helm após as tentativas." >&2
  return 1
}

# Aguarda o registro do CRD usado pelos manifests de Ingress da aplicação.
wait_for_ingress_api() {
  local attempt

  echo "Aguardando o CRD ${INGRESS_CLASS_PARAMETERS_CRD} ser registrado..."
  if ! kubectl wait \
    --for=condition=Established \
    "crd/${INGRESS_CLASS_PARAMETERS_CRD}" \
    --timeout=180s; then
    
    echo "Erro: o CRD ${INGRESS_CLASS_PARAMETERS_CRD} não foi estabelecido." >&2
    kubectl get crd "${INGRESS_CLASS_PARAMETERS_CRD}" >&2 || true
    return 1
  fi

  for attempt in {1..30}; do
    if kubectl api-resources \
      --api-group=ingress.oraclecloud.com 2>/dev/null \
      | awk '$1 == "ingressclassparameters" { found = 1 } END { exit !found }'; then
      
      echo "A API IngressClassParameters está disponível."
      return 0
    fi

    echo "Aguardando a API IngressClassParameters ficar disponível (${attempt}/30)..."
    sleep 2
  done

  echo "Erro: a API IngressClassParameters não ficou disponível." >&2
  return 1
}

# Confirma que os pods do controlador foram criados e estão prontos.
verify_installation() {
  local controller_pods=""
  local attempt

  echo "Validando a instalação do OCI Native Ingress Controller..."

  # O Helm pode terminar antes de os pods serem observáveis pelo API Server.
  # Este é o selector recomendado pela documentação oficial do controlador.
  for attempt in {1..60}; do
    controller_pods="$(kubectl get pods \
      --namespace "${NATIVE_INGRESS_NAMESPACE}" \
      --selector='app.kubernetes.io/name=oci-native-ingress-controller' \
      --output name 2>/dev/null || true)"

    if [[ -n "${controller_pods}" ]]; then
      break
    fi

    echo "Aguardando os pods do controlador serem criados (${attempt}/60)..."
    sleep 5
  done

  if [[ -z "${controller_pods}" ]]; then
    echo "Erro: nenhum pod do controlador foi criado no namespace ${NATIVE_INGRESS_NAMESPACE}." >&2
    echo "Diagnóstico dos recursos existentes:"

    kubectl get all --namespace "${NATIVE_INGRESS_NAMESPACE}" || true
    kubectl get events --namespace "${NATIVE_INGRESS_NAMESPACE}" --sort-by=.lastTimestamp || true

    echo "Recursos do controlador em todos os namespaces:"
    kubectl get deployments,pods \
      --all-namespaces \
      --selector='app.kubernetes.io/name=oci-native-ingress-controller' || true

    echo "Status do release Helm:"
    helm status "${RELEASE_NAME}" \
      --namespace "${HELM_RELEASE_NAMESPACE}" || true

    echo "Manifest do release Helm (recursos principais):"
    helm get manifest "${RELEASE_NAME}" \
      --namespace "${HELM_RELEASE_NAMESPACE}" 2>/dev/null \
      | grep --extended-regexp '^(kind:|  name:|  namespace:)' || true

    exit 1
  fi

  # Uma réplica Running já permite que o controlador processe os recursos.
  # Não aguardamos todas as réplicas ficarem Ready, pois uma réplica secundária
  # pode estar sendo recriada sem impedir a operação do controlador líder.
  local running_pod=""
  local running_pods=()
  
  for attempt in {1..180}; do
    mapfile -t running_pods < <(kubectl get pods \
      --namespace "${NATIVE_INGRESS_NAMESPACE}" \
      --selector='app.kubernetes.io/name=oci-native-ingress-controller' \
      --field-selector=status.phase=Running \
      --output name 2>/dev/null || true)
    running_pod="${running_pods[0]:-}"

    if [[ -n "${running_pod}" ]]; then
      echo "Pelo menos um pod do controlador está Running: ${running_pod}"
      break
    fi

    echo "Aguardando pelo menos um pod do controlador ficar Running (${attempt}/180)..."
    sleep 5
  done

  if [[ -z "${running_pod}" ]]; then
    echo "Erro: nenhum pod do controlador ficou Running. Diagnóstico:" >&2
    kubectl get pods \
      --namespace "${NATIVE_INGRESS_NAMESPACE}" \
      --selector='app.kubernetes.io/name=oci-native-ingress-controller' \
      --output wide >&2 || true

    while IFS= read -r pod_name; do
      echo "Descrição do pod ${pod_name}:" >&2
      kubectl describe "${pod_name}" \
        --namespace "${NATIVE_INGRESS_NAMESPACE}" >&2 || true

      echo "Logs do pod ${pod_name}:" >&2
      kubectl logs "${pod_name}" \
        --namespace "${NATIVE_INGRESS_NAMESPACE}" \
        --all-containers \
        --tail=200 >&2 || true
    done < <(kubectl get pods \
      --namespace "${NATIVE_INGRESS_NAMESPACE}" \
      --selector='app.kubernetes.io/name=oci-native-ingress-controller' \
      --output name 2>/dev/null || true)

    exit 1
  fi

  kubectl get pods \
    --namespace "${NATIVE_INGRESS_NAMESPACE}" \
    --selector='app.kubernetes.io/name=oci-native-ingress-controller' \
    --output wide

  wait_for_ingress_api
}

# Execução principal

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
  usage
  exit 0
fi

if [[ "$#" -ne 0 ]]; then
  echo "Erro: argumento não reconhecido: ${1}" >&2
  usage >&2
  exit 1
fi

trap cleanup EXIT

check_dependencies
validate_configuration
configure_kubeconfig
install_cert_manager
clone_repository
install_controller
verify_installation

echo "OCI Native Ingress Controller instalado com sucesso no modo standalone."
