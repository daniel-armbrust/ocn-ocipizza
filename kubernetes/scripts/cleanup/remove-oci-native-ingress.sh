#!/usr/bin/env bash

# Entry point de cleanup do OCI Native Ingress Controller.
set -euo pipefail

exec bash "${OCI_PRIMARY_SOURCE_DIR}/kubernetes/scripts/oci-native-ingress/undeploy-standalone.sh"
