#!/usr/bin/env bash

# Abre o túnel local para o Kubernetes API Server por uma sessão OCI Bastion.

set -Eeuo pipefail

readonly DEFAULT_LOCAL_PORT="6443"
readonly DEFAULT_PRIVATE_KEY="${REPO_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}/terraform/keys/bastion"

BASTION_SESSION_ID="${BASTION_SESSION_ID:-}"
PRIVATE_KEY_PATH="${PRIVATE_KEY_PATH:-$DEFAULT_PRIVATE_KEY}"
LOCAL_PORT="${LOCAL_PORT:-$DEFAULT_LOCAL_PORT}"

# Exibe a ajuda e os parâmetros necessários para abrir o túnel.
usage() {
  cat <<'EOF'
Uso:
  BASTION_SESSION_ID=<ocid> [PRIVATE_KEY_PATH=terraform/keys/bastion] \
    [LOCAL_PORT=6443] ./port-forward-kube-api.sh

A sessão deve ser criada pelo Terraform antes da execução deste script.
EOF
}

# Valida dependências, arquivos e variáveis antes de solicitar o comando SSH.
validate() {
  command -v oci >/dev/null 2>&1 || {
    printf 'Erro: o OCI CLI não está instalado ou não está no PATH.\n' >&2
    exit 1
  }

  command -v ssh >/dev/null 2>&1 || {
    printf 'Erro: o cliente SSH não está instalado ou não está no PATH.\n' >&2
    exit 1
  }

  [[ -n "$BASTION_SESSION_ID" ]] || {
    usage
    exit 1
  }

  [[ -f "$PRIVATE_KEY_PATH" ]] || {
    printf 'Erro: chave privada não encontrada: %s\n' "$PRIVATE_KEY_PATH" >&2
    exit 1
  }
  chmod 0400 "$PRIVATE_KEY_PATH"
}

# Obtém o comando oficial de conexão e substitui os placeholders locais.
connect() {
  local command_template command
  
  command_template="$(oci bastion session get \
    --session-id "$BASTION_SESSION_ID" \
    --query 'data."ssh-metadata".command' \
    --raw-output)"
  
  command="${command_template//<privateKey>/$PRIVATE_KEY_PATH}"
  command="${command//<localPort>/$LOCAL_PORT}"

  printf 'Abrindo o port-forward do Kubernetes API em localhost:%s...\n' "$LOCAL_PORT"
  printf 'Mantenha este processo em execução enquanto usar o cluster.\n'
  exec bash -c "$command"
}

validate
connect
