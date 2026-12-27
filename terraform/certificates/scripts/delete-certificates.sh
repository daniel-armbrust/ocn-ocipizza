#!/usr/bin/env bash

# A Function fn-certificate-renewer cria os certificados; este script agenda
# a exclusão dos certificados gerados por esse pipeline durante o destroy do Terraform.

set -euo pipefail

ACTION="${1:-apply}"
CERTIFICATE_NAME="${2:-}"
OCI_OPTIONS=()

# Valida a disponibilidade das ferramentas exigidas pelo script.
validate_commands() {
  local command

  for command in "$@"; do
    if ! command -v "$command" >/dev/null 2>&1; then
      echo "O comando $command é obrigatório." >&2
      return 1
    fi
  done
}

# Configura as opções comuns da OCI CLI para a região informada.
configure_oci_cli() {
  OCI_OPTIONS=(--region "$OCI_REGION")

  if [[ -n "${OCI_CONFIG_FILE_PROFILE:-}" ]]; then
    OCI_OPTIONS+=(--profile "$OCI_CONFIG_FILE_PROFILE")
  fi

  if [[ -n "${OCI_CONFIG_FILE:-}" ]]; then
    OCI_OPTIONS+=(--config-file "$OCI_CONFIG_FILE")
  fi
}

# Executa a OCI CLI com as opções regionais configuradas.
oci_cli() {
  oci "${OCI_OPTIONS[@]}" "$@"
}

# Localiza um único certificado reutilizável pelo nome configurado.
resolve_certificate() {
  local certificates_json
  local certificate_count

  local certificate_items_query='[
    (.data // [] | flatten[] | select(type == "object"))
    | select(."lifecycle-state" != "DELETED")
  ]'

  certificates_json="$(oci_cli certs-mgmt certificate list \
    --compartment-id "$OCI_COMPARTMENT_ID" \
    --name "$CERTIFICATE_NAME" \
    --all \
    --output json)"

  certificate_count="$(jq "$certificate_items_query | length" \
    <<<"$certificates_json")"

  if ((certificate_count > 1)); then
    echo "Mais de um certificado ativo foi encontrado com o nome $CERTIFICATE_NAME." >&2
    return 1
  fi

  jq -c "$certificate_items_query | .[0] // empty" \
    <<<"$certificates_json"
}

# Confirma que o certificado não possui associações antes da exclusão.
validate_certificate_has_no_associations() {
  local certificate_id="$1"
  local associations_json
  local association_count

  associations_json="$(oci_cli certs-mgmt association list \
    --compartment-id "$OCI_COMPARTMENT_ID" \
    --certificates-resource-id "$certificate_id" \
    --association-type CERTIFICATE \
    --all)"

  association_count="$(jq '
    (.data.items // .data // [])
    | flatten
    | map(select(type == "object"))
    | length
  ' <<<"$associations_json")"

  if ((association_count > 0)); then
    echo "O certificado $CERTIFICATE_NAME possui $association_count associação(ões); remova-as antes do destroy." >&2
    return 1
  fi
}

# Agenda a exclusão do certificado externo para dez dias no futuro.
schedule_certificate_deletion() {
  local certificate_json
  local certificate_id
  local lifecycle_state
  local time_of_deletion

  certificate_json="$(resolve_certificate)"

  if [[ -z "$certificate_json" ]]; then
    echo "Certificado $CERTIFICATE_NAME não encontrado; nenhuma exclusão necessária."
    return 0
  fi

  certificate_id="$(jq -r '.id' <<<"$certificate_json")"
  lifecycle_state="$(jq -r '."lifecycle-state"' <<<"$certificate_json")"

  case "$lifecycle_state" in
    PENDING_DELETION|SCHEDULING_DELETION|DELETING)
      echo "A exclusão do certificado $CERTIFICATE_NAME já está agendada."
      return 0
      ;;

    ACTIVE|FAILED)
      ;;

    *)
      echo "O certificado $CERTIFICATE_NAME está no estado $lifecycle_state e não pode ser excluído com segurança." >&2
      return 1
      ;;
  esac

  validate_certificate_has_no_associations "$certificate_id"

  # O OCI Certificates exige uma data futura; usamos dez dias para permitir
  # o cancelamento da exclusão antes que o certificado seja removido.
  time_of_deletion="$(date -u -d '+10 days' '+%Y-%m-%dT%H:%M:%SZ')"

  oci_cli certs-mgmt certificate schedule-deletion \
    --certificate-id "$certificate_id" \
    --time-of-deletion "$time_of_deletion" >/dev/null

  echo "Exclusão do certificado $CERTIFICATE_NAME agendada para $time_of_deletion no OCI Certificates."
}

if [[ ! "$ACTION" =~ ^(apply|destroy)$ ]]; then
  echo "Ação inválida: $ACTION. Use apply ou destroy." >&2
  exit 1
fi

if [[ ! "$CERTIFICATE_NAME" =~ ^[a-zA-Z0-9._-]+$ ]]; then
  echo "Nome inválido para o certificado: $CERTIFICATE_NAME." >&2
  exit 1
fi

if [[ "$ACTION" == "apply" ]]; then
  echo "Ciclo de exclusão do certificado $CERTIFICATE_NAME registrado no Terraform."
  exit 0
fi

: "${OCI_COMPARTMENT_ID:=${TF_VAR_compartment_id:-${COMPARTMENT_ID:-}}}"
: "${OCI_COMPARTMENT_ID:?Defina OCI_COMPARTMENT_ID ou TF_VAR_compartment_id.}"
: "${OCI_REGION:?Defina OCI_REGION.}"

validate_commands oci jq date
configure_oci_cli
schedule_certificate_deletion
