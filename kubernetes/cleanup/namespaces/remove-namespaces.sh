#!/usr/bin/env bash

# Entry point de cleanup dos namespaces da aplicação.
set -euo pipefail

exec bash "${OCI_PRIMARY_SOURCE_DIR}/kubernetes/namespaces/scripts/remove-namespaces.sh"
