#!/bin/bash

set -e

# Este script somente inicia o serviço em modo de desenvolvimento.
# A preparação do ambiente e a carga dos dados são responsabilidades do
# bootstrap.sh.

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

# Variáveis exportadas pelo ambiente externo têm precedência sobre o .env.
declare -A ENVIRONMENT_OVERRIDES

for variable in \
    APP_NAME APP_ENV DEBUG LOG_LEVEL OCI_LOG_ID \
    PERSISTENCE_PROVIDER NOSQL_PROVIDER \
    NOSQL_TABLE_NAME NOSQL_ENDPOINT NOSQL_COMPARTMENT_ID \
    DATABASE_URL HTTP_CLIENT_TIMEOUT \
    OBJECTSTORAGE_PROVIDER OBJECTSTORAGE_ENDPOINT OBJECTSTORAGE_BUCKET \
    OBJECTSTORAGE_WRITE_REGION \
    OBJECTSTORAGE_ACCESS_KEY OBJECTSTORAGE_SECRET_KEY \
    OBJECTSTORAGE_COMPARTMENT_ID OCI_REGION OCI_AUTH_MODE \
    OCI_CONFIG_FILE OCI_CONFIG_PROFILE JWT_ISSUER JWT_AUDIENCE \
    JWT_JWKS_URL; do
    if [[ -v "$variable" ]]; then
        ENVIRONMENT_OVERRIDES["$variable"]="${!variable}"
    fi
done

if [ -f '.env' ]; then
    set -a
    source .env
    set +a
fi

for variable in "${!ENVIRONMENT_OVERRIDES[@]}"; do
    export "$variable=${ENVIRONMENT_OVERRIDES[$variable]}"
done

# Valores padrão utilizados quando não foram definidos no ambiente ou no .env.
export APP_NAME="${APP_NAME:-pizza-service}"
export APP_ENV="${APP_ENV:-development}"
export DEBUG="${DEBUG:-true}"
export LOG_LEVEL="${LOG_LEVEL:-INFO}"
export OCI_LOG_ID="${OCI_LOG_ID:-}"

export PERSISTENCE_PROVIDER="${PERSISTENCE_PROVIDER:-nosql}"

export NOSQL_PROVIDER="${NOSQL_PROVIDER:-local}"
export NOSQL_TABLE_NAME="${NOSQL_TABLE_NAME:-pizzas}"
export NOSQL_ENDPOINT="${NOSQL_ENDPOINT:-http://localhost:18080}"
export NOSQL_COMPARTMENT_ID="${NOSQL_COMPARTMENT_ID:-}"

export DATABASE_URL="${DATABASE_URL:-}"
export HTTP_CLIENT_TIMEOUT="${HTTP_CLIENT_TIMEOUT:-10.0}"

export OBJECTSTORAGE_PROVIDER="${OBJECTSTORAGE_PROVIDER:-minio}"
export OBJECTSTORAGE_ENDPOINT="${OBJECTSTORAGE_ENDPOINT:-http://localhost:9000}"
export OBJECTSTORAGE_BUCKET="${OBJECTSTORAGE_BUCKET:-pizza-images}"
export OBJECTSTORAGE_WRITE_REGION="${OBJECTSTORAGE_WRITE_REGION:-}"
export OBJECTSTORAGE_ACCESS_KEY="${OBJECTSTORAGE_ACCESS_KEY:-minioadmin}"
export OBJECTSTORAGE_SECRET_KEY="${OBJECTSTORAGE_SECRET_KEY:-minioadmin}"
export OBJECTSTORAGE_COMPARTMENT_ID="${OBJECTSTORAGE_COMPARTMENT_ID:-}"

export OCI_AUTH_MODE="${OCI_AUTH_MODE:-}"
export OCI_REGION="${OCI_REGION:-}"
export OCI_CONFIG_FILE="${OCI_CONFIG_FILE:-${HOME}/.oci/config}"
export OCI_CONFIG_PROFILE="${OCI_CONFIG_PROFILE:-DEFAULT}"

export JWT_ISSUER="${JWT_ISSUER:-user-service}"
export JWT_AUDIENCE="${JWT_AUDIENCE:-ocipizza}"
export JWT_JWKS_URL="${JWT_JWKS_URL:-http://localhost:8002/.well-known/jwks.json}"

# Valida as configurações antes de iniciar a aplicação para evitar falhas
# tardias durante a criação dos clientes de persistência e Object Storage.
if [ "${PERSISTENCE_PROVIDER}" != 'nosql' ] && \
   [ "${PERSISTENCE_PROVIDER}" != 'sqlalchemy' ]; then
    echo "Provider de persistência não suportado: ${PERSISTENCE_PROVIDER}"
    exit 1
fi

if [ "${NOSQL_PROVIDER}" != 'local' ] && \
   [ "${NOSQL_PROVIDER}" != 'oci' ]; then
    echo "Provider NoSQL não suportado: ${NOSQL_PROVIDER}"
    echo "Utilize NOSQL_PROVIDER=local ou NOSQL_PROVIDER=oci."
    exit 1
fi

if [ "${PERSISTENCE_PROVIDER}" = 'nosql' ] && \
   [ "${NOSQL_PROVIDER}" != 'local' ] && \
   [ -z "${NOSQL_COMPARTMENT_ID}" ]; then
    echo 'Erro: NOSQL_COMPARTMENT_ID é obrigatório quando '
    echo 'NOSQL_PROVIDER for diferente de local.'
    exit 1
fi

if [ "${OBJECTSTORAGE_PROVIDER}" != 'minio' ] && \
   [ "${OBJECTSTORAGE_PROVIDER}" != 'oci' ]; then
    echo "Provider Object Storage não suportado: ${OBJECTSTORAGE_PROVIDER}"
    echo "Utilize OBJECTSTORAGE_PROVIDER=minio ou "\
        "OBJECTSTORAGE_PROVIDER=oci."
    exit 1
fi

if [ "${OBJECTSTORAGE_PROVIDER}" = 'minio' ]; then
    if [ -z "${OBJECTSTORAGE_ACCESS_KEY}" ] || \
       [ -z "${OBJECTSTORAGE_SECRET_KEY}" ]; then
        echo 'Erro: OBJECTSTORAGE_ACCESS_KEY e '
        echo 'OBJECTSTORAGE_SECRET_KEY são obrigatórios no provider minio.'
        exit 1
    fi
fi

if [ "${OBJECTSTORAGE_PROVIDER}" = 'oci' ] && \
   [ -z "${OBJECTSTORAGE_WRITE_REGION}" ]; then
    echo 'Erro: OBJECTSTORAGE_WRITE_REGION é obrigatória no provider OCI.'
    exit 1
fi

if [ "${NOSQL_PROVIDER}" = 'oci' ] || \
   [ "${OBJECTSTORAGE_PROVIDER}" = 'oci' ]; then
    if [ "${OCI_AUTH_MODE}" != 'config_file' ] && \
       [ "${OCI_AUTH_MODE}" != 'instance_principal' ] && \
       [ "${OCI_AUTH_MODE}" != 'resource_principal' ]; then
        echo "Modo de autenticação OCI não suportado: ${OCI_AUTH_MODE}"
        echo 'Utilize OCI_AUTH_MODE=config_file, instance_principal ou '
        echo 'resource_principal.'
        exit 1
    fi
fi

if [ "${OCI_AUTH_MODE}" = 'config_file' ] && \
   { [ "${NOSQL_PROVIDER}" = 'oci' ] || \
     [ "${OBJECTSTORAGE_PROVIDER}" = 'oci' ]; } && \
   [ ! -f "${OCI_CONFIG_FILE}" ]; then
    echo "Erro: arquivo de configuração OCI não encontrado: ${OCI_CONFIG_FILE}"
    exit 1
fi

# O ambiente virtual e as dependências são preparados pelo bootstrap.sh.
if [ ! -x '.venv/bin/python' ]; then
    echo 'Erro: ambiente virtual não encontrado.'
    echo 'Execute ./bootstrap.sh antes de iniciar o serviço.'
    exit 1
fi

echo 'Ativando ambiente virtual...'
source .venv/bin/activate

echo 'Iniciando pizza-service em modo de desenvolvimento...'

python -m uvicorn app.main:app \
    --host 0.0.0.0 \
    --port 8001 \
    --reload
