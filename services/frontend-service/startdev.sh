#!/bin/bash

set -e

# Variáveis utilizadas pelo frontend-service em desenvolvimento.
export APP_ENV="development"
export LOG_LEVEL="INFO"
export OCI_REGION="${OCI_REGION:-sa-saopaulo-1}"
export HTTP_CLIENT_TIMEOUT="10"

# Chaves utilizadas pelas sessões internas e pela proteção CSRF
# mantidas pelo frontend-service.
export SESSION_SECRET_KEY="!!!Sup3rS3cr3t0!!!"
export CSRF_SECRET_KEY="!!!Sup3rS3cr3t0!!!"

# URLs dos microserviços acessíveis a partir da máquina local.
export PIZZA_SERVICE_URL="http://localhost:8001"
export USER_SERVICE_URL="http://localhost:8002"
export DELIVERY_SERVICE_URL="http://localhost:8003"
export ORDER_SERVICE_URL="http://localhost:8004"

# Serviço REDIS
export REDIS_ENDPOINT="redis://127.0.0.1:16379/0"

# ----------------------------------
# Ambiente virtual
# ----------------------------------

if [ ! -d ".venv" ]; then
    echo "Criando ambiente virtual..."
    python3.11 -m venv .venv
fi

echo "Ativando ambiente virtual..."
source .venv/bin/activate


# ----------------------------------
# Dependências
# ----------------------------------

echo "Instalando dependências..."
pip install -r requirements.txt


# ----------------------------------
# Aplicação
# ----------------------------------

echo "Iniciando frontend-service em modo de desenvolvimento..."

uvicorn app.main:app \
    --host 0.0.0.0 \
    --port 8010 \
    --reload
