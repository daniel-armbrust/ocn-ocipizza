#!/usr/bin/env bash

# Exibe o endereço IPv4 público observado pelo serviço ifconfig.me.

set -Eeuo pipefail

readonly PUBLIC_IP_URL="https://ifconfig.me/ip"

# Valida se o cliente HTTP necessário está disponível.
validate_dependencies() {
  if ! command -v curl >/dev/null 2>&1; then
    printf 'Erro: o comando curl não está instalado ou não está no PATH.\n' >&2
    exit 1
  fi
}

# Consulta o endereço IPv4 público do operador.
get_public_ip() {
  local ip
  ip="$(curl --fail --silent --show-error --ipv4 --max-time 10 "$PUBLIC_IP_URL" | tr -d '\r\n')"

  if [[ ! "$ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
    printf 'Erro: a resposta do serviço não é um endereço IPv4 válido.\n' >&2
    exit 1
  fi

  printf '%s' "$ip"
}

# Consulta e imprime o endereço em JSON para o data source external do Terraform.
print_terraform_result() {
  printf '{"ip":"%s"}\n' "$(get_public_ip)"
}

# Consulta e imprime somente o endereço IPv4 público do operador.
print_public_ip() {
  get_public_ip
  printf '\n'
}

validate_dependencies

if [[ "${1:-}" == "--terraform" ]]; then
  print_terraform_result
else
  print_public_ip
fi
