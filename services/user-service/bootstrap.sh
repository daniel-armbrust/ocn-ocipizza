#!/bin/bash

#
# bootstrap.sh - user-service
#
# Script de inicialização do user-service em development ou production.
#
# Este script prepara o ambiente local de desenvolvimento ou o schema de
# produção por meio do OCI DevOps, conforme o valor de APP_ENV.
#
# Etapas executadas:
#
# 1. Verifica se o script está sendo executado a partir do diretório raiz
#    do user-service.
#
# 2. Define as configurações utilizadas pelo ambiente local de desenvolvimento,
#    incluindo host, porta, usuário e senha do MySQL.
#
# 3. Verifica se o Python 3.11 está disponível.
#
# 4. Verifica se o ambiente virtual Python (.venv) já existe e cria um novo
#    ambiente quando necessário.
#
# 5. Ativa o ambiente virtual Python.
#
# 6. Atualiza o pip.
#
# 7. Instala as dependências Python declaradas em requirements.txt.
#
# 8. Gera as chaves RSA de 2048 bits utilizadas para assinar e validar os
#    tokens JWT, caso elas ainda não existam.
#
# 9. Verifica se o arquivo .env existe e, quando necessário, cria o arquivo
#    com as configurações padrão do ambiente de desenvolvimento.
#
# 10. Verifica os clientes do MySQL e aguarda o servidor ficar disponível.
#
# 11. Cria o banco de dados "users" e o usuário utilizado pelo serviço,
#     caso ainda não existam.
#
# 12. Verifica a estrutura do Alembic e a inicializa quando necessário.
#
# 13. Verifica se existem migrations e gera a migration inicial quando
#     nenhuma migration estiver disponível.
#
# 14. Aplica todas as migrations e atualiza o schema do banco de dados.
#
# 15. Cria os usuários de demonstração e o usuário administrador que ainda
#     não estiverem cadastrados.
#
# 16. Exibe uma mensagem indicando a conclusão do processo.
#
# Em development, o script utiliza as configurações locais e prepara os dados
# de demonstração. Em production, ele usa Resource Principal para recuperar as
# credenciais do OCI Vault, prepara o schema do serviço, aplica as migrations
# existentes e cria o usuário administrador inicial quando necessário.
#
# Uso:
#
#     ./bootstrap.sh
#
# O script deve ser executado a partir do diretório raiz do user-service.
#

set -e

# Configurações utilizadas pelo ambiente local de desenvolvimento.

MYSQL_HOST='127.0.0.1'
MYSQL_PORT='13306'

MYSQL_ROOT_USER='root'
MYSQL_ROOT_PASSWORD='root'

DATABASE_NAME='users'
DATABASE_USER='user_service'
DATABASE_PASSWORD='user_service'

APP_ENV="${APP_ENV:-development}"

VENV_DIR='.venv'
ENV_FILE='.env'

JWT_SECRETS_DIR='secrets'
JWT_PRIVATE_KEY_FILE="${JWT_SECRETS_DIR}/jwt_private_key.pem"
JWT_PUBLIC_KEY_FILE="${JWT_SECRETS_DIR}/jwt_public_key.pem"

# Armazena os valores fornecidos pelo ambiente antes de carregar o .env.
declare -A ENVIRONMENT_OVERRIDES

# Exibe uma etapa do bootstrap em um bloco destacado no terminal.
display_step() {
    local message="$1"
    local width=64
    local border
    local padding

    printf -v border '%*s' "$width" ''
    border=${border// /#}
    printf -v padding '%*s' "$((width - 4 - ${#message}))" ''

    echo
    echo "$border"
    echo "# $message$padding #"
    echo "$border"
    echo
}

# Executa o bootstrap seguro usado pelo OCI DevOps no ambiente de produção.
bootstrap_production() {
    if [ "${OCI_AUTH_MODE:-}" != 'resource_principal' ]; then
        echo 'Erro: OCI_AUTH_MODE deve ser resource_principal em production.'
        return 1
    fi

    # O production bootstrap executa antes do carregamento do .env. Essas
    # configurações são necessárias quando o Alembic importa Settings.
    export MESSAGING_PROVIDER="${MESSAGING_PROVIDER:-oci_queue}"
    export JWT_KEY_PROVIDER="${JWT_KEY_PROVIDER:-oci}"

    : "${MYSQL_ADMIN_CREDENTIALS_SECRET_ID:?Defina MYSQL_ADMIN_CREDENTIALS_SECRET_ID.}"
    : "${DATABASE_CREDENTIALS_SECRET_ID:?Defina DATABASE_CREDENTIALS_SECRET_ID.}"

    export DATABASE_HOST="${DATABASE_HOST:-mysql-write.gru.ocipizza.internal}"
    export DATABASE_PORT="${DATABASE_PORT:-3306}"
    export DATABASE_NAME="${DATABASE_NAME:-users}"

    if [ ! -f 'alembic.ini' ] || [ ! -f 'alembic/env.py' ]; then
        echo 'Erro: migrations do Alembic não foram encontradas.'
        return 1
    fi

    display_step 'Preparando o banco do user-service em production'

    python <<'PYTHON'
import base64
import json
import os
import re
import ssl
import uuid
from urllib.parse import quote_plus

import oci
import pymysql
from alembic import command
from alembic.config import Config
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session


def read_json_secret(
    secrets_client: oci.secrets.SecretsClient,
    secret_id: str,
) -> dict[str, str]:
    """Recupera e valida um documento JSON de credenciais do OCI Vault."""

    response = secrets_client.get_secret_bundle(
        secret_id=secret_id,
        stage='CURRENT',
    )

    encoded_content = response.data.secret_bundle_content.content
    content = base64.b64decode(encoded_content).decode('utf-8')
    credentials = json.loads(content)

    username = credentials.get('username')
    password = credentials.get('password')

    if not isinstance(username, str) or not username:
        raise ValueError(f'Secret {secret_id} não contém username válido.')

    if not isinstance(password, str) or not password:
        raise ValueError(f'Secret {secret_id} não contém password válido.')

    return {
        'username': username,
        'password': password,
    }


database_host = os.environ['DATABASE_HOST']
database_port = int(os.environ['DATABASE_PORT'])
database_name = os.environ['DATABASE_NAME']

if not re.fullmatch(r'[a-z][a-z0-9_]{0,63}', database_name):
    raise ValueError('DATABASE_NAME contém caracteres inválidos.')

signer = oci.auth.signers.get_resource_principals_signer()
secrets_client = oci.secrets.SecretsClient(
    config={'region': signer.region},
    signer=signer,
)

admin_credentials = read_json_secret(
    secrets_client,
    os.environ['MYSQL_ADMIN_CREDENTIALS_SECRET_ID'],
)

database_credentials = read_json_secret(
    secrets_client,
    os.environ['DATABASE_CREDENTIALS_SECRET_ID'],
)

database_username = database_credentials['username']

if not re.fullmatch(r'[a-z][a-z0-9_]{0,31}', database_username):
    raise ValueError('O username do Secret do user-service é inválido.')

ssl_context = ssl.create_default_context()
ssl_context.check_hostname = False
ssl_context.verify_mode = ssl.CERT_NONE

connection = pymysql.connect(
    host=database_host,
    port=database_port,
    user=admin_credentials['username'],
    password=admin_credentials['password'],
    charset='utf8mb4',
    connect_timeout=15,
    # O SSLContext explícito torna TLS obrigatório. A validação da CA e do
    # hostname permanece desabilitada porque o certificado SYSTEM não possui
    # uma CA disponível no trust store do Managed Build.
    ssl=ssl_context,
)

try:
    with connection.cursor() as cursor:
        cursor.execute("SHOW SESSION STATUS LIKE 'Ssl_cipher'")
        ssl_cipher = cursor.fetchone()[1]

        if not ssl_cipher:
            raise RuntimeError('A conexão com o MySQL não está usando TLS.')

        cursor.execute(
            f'CREATE DATABASE IF NOT EXISTS `{database_name}` '
            'CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci'
        )

        cursor.execute(
            f"CREATE USER IF NOT EXISTS '{database_username}'@'%%' "
            'IDENTIFIED BY %s',
            (database_credentials['password'],),
        )

        cursor.execute(
            f"ALTER USER '{database_username}'@'%%' IDENTIFIED BY %s",
            (database_credentials['password'],),
        )

        cursor.execute(
            f"GRANT ALL PRIVILEGES ON `{database_name}`.* "
            f"TO '{database_username}'@'%'"
        )

    connection.commit()
finally:
    connection.close()

database_url = (
    'mysql+pymysql://'
    f"{quote_plus(database_username)}:"
    f"{quote_plus(database_credentials['password'])}@"
    f'{database_host}:{database_port}/{database_name}'
    '?ssl_verify_cert=false'
)

os.environ['DATABASE_WRITE_URL'] = database_url
os.environ['DATABASE_READ_URL'] = database_url
os.environ['PERSISTENCE_PROVIDER'] = 'sqlalchemy'

from app.repositories.orm.user_orm import UserORM
from app.services.user_password_service import UserPasswordService
from app.utils.utils import now_utc, uuid_to_bin

alembic_config = Config('alembic.ini')
command.upgrade(alembic_config, 'head')

engine = create_engine(database_url)
password_service = UserPasswordService(
    user_repository=None,
    user_password_reset_token_repository=None,
    token_service=None,
    user_email_service=None,
    unit_of_work=None,
)

with Session(engine) as session:
    admin_email = 'admin@ocipizza.com.br'
    admin_user = session.scalar(
        select(UserORM).where(UserORM.email == admin_email)
    )

    if admin_user is None:
        now = now_utc()
        session.add(
            UserORM(
                id=uuid_to_bin(
                    uuid.UUID('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')
                ),
                full_name='Administrador',
                email=admin_email,
                whatsapp='11900030000',
                confirmed=True,
                is_admin=True,
                is_kitchen=False,
                password_hash=password_service.hash_password(
                    'AdminPassword123!'
                ),
                created_at=now,
                updated_at=now,
            )
        )
        session.commit()
        print('Usuário administrador inicial criado com sucesso.')
    else:
        print('Usuário administrador inicial já existe.')

print(
    'Schema, migrations e dados iniciais do user-service '
    'configurados com sucesso.'
)
PYTHON
}

# Acrescenta uma configuração ausente ao .env sem sobrescrever valores
# definidos pelo desenvolvedor.
ensure_env_variable() {
    local name="$1"
    local value="$2"

    if ! grep -q "^${name}=" "$ENV_FILE"; then
        printf '%s=%s\n' "$name" "$value" >> "$ENV_FILE"
        echo "Configuração ${name} adicionada ao arquivo .env."
    fi
}

# Variáveis exportadas pelo ambiente externo têm precedência sobre o .env.
for variable in \
    APP_NAME APP_ENV DEBUG LOG_LEVEL OCI_LOG_ID \
    PERSISTENCE_PROVIDER DATABASE_WRITE_URL DATABASE_READ_URL \
    MESSAGING_PROVIDER QUEUE_NAME RABBITMQ_HOST RABBITMQ_PORT \
    RABBITMQ_USERNAME RABBITMQ_PASSWORD OCI_QUEUE_ID \
    OCI_REGION OCI_AUTH_MODE OCI_CONFIG_FILE OCI_CONFIG_PROFILE \
    JWT_KEY_PROVIDER JWT_ISSUER JWT_AUDIENCE \
    JWT_ACCESS_TOKEN_EXPIRATION_MINUTES JWT_PRIVATE_KEY_PATH \
    JWT_PUBLIC_KEY_PATH JWT_PRIVATE_KEY_SECRET_ID \
    REFRESH_TOKEN_EXPIRATION_DAYS; do

    if [[ -v "$variable" ]]; then
        ENVIRONMENT_OVERRIDES["$variable"]="${!variable}"
    fi

done

display_step 'Iniciando o bootstrap do user-service'

case "$APP_ENV" in
    development | production)
        ;;

    *)
        echo 'Erro: APP_ENV deve ser development ou production.'
        exit 1
        ;;
esac

# Verifica se o script está sendo executado na raiz do user-service.

if [ ! -f 'requirements.txt' ]; then
    echo 'Erro: requirements.txt não encontrado.'
    echo 'Execute este script a partir do diretório raiz do user-service.'
    exit 1
fi

# Verifica se o Python 3.11 está disponível.

if ! command -v python3.11 >/dev/null 2>&1; then
    echo 'Erro: Python 3.11 não foi encontrado.'
    exit 1
fi

display_step 'Preparando o ambiente virtual Python'

if [ ! -d "$VENV_DIR" ]; then
    echo 'Criando ambiente virtual Python...'
    python3.11 -m venv "$VENV_DIR"
else
    echo 'Ambiente virtual Python já existe.'
fi

# Ativa o ambiente virtual Python.
source "$VENV_DIR/bin/activate"

display_step 'Atualizando o pip'
python -m pip install --upgrade pip

display_step 'Instalando as dependências Python'
python -m pip install --no-cache-dir -r requirements.txt

if [ "$APP_ENV" = 'production' ]; then
    bootstrap_production
    display_step 'Bootstrap do user-service concluído com sucesso'
    exit 0
fi

# Gera o par de chaves JWT somente quando ele ainda não estiver completo.
if [ ! -f "$JWT_PRIVATE_KEY_FILE" ] || [ ! -f "$JWT_PUBLIC_KEY_FILE" ]; then
    display_step 'Gerando chaves RSA para os tokens JWT'

    if ! command -v openssl >/dev/null 2>&1; then
        echo 'Erro: OpenSSL não foi encontrado.'
        exit 1
    fi

    mkdir -p "$JWT_SECRETS_DIR"

    if [ ! -f "$JWT_PRIVATE_KEY_FILE" ]; then
        openssl genpkey \
            -algorithm RSA \
            -pkeyopt rsa_keygen_bits:2048 \
            -out "$JWT_PRIVATE_KEY_FILE"
    fi

    openssl pkey \
        -in "$JWT_PRIVATE_KEY_FILE" \
        -pubout \
        -out "$JWT_PUBLIC_KEY_FILE"

    chmod 600 "$JWT_PRIVATE_KEY_FILE"
    chmod 644 "$JWT_PUBLIC_KEY_FILE"

    echo 'Chaves JWT criadas no diretório secrets.'
fi

display_step 'Configurando o arquivo .env do ambiente local'

if [ ! -f "$ENV_FILE" ]; then
    echo 'Criando arquivo .env para desenvolvimento local...'

    cat > "$ENV_FILE" <<EOF
APP_NAME=user-service
APP_ENV=development
DEBUG=true

OCI_REGION=sa-saopaulo-1
OCI_AUTH_MODE=
OCI_CONFIG_FILE=
OCI_CONFIG_PROFILE=DEFAULT

# Persistência
PERSISTENCE_PROVIDER=sqlalchemy

DATABASE_WRITE_URL=mysql+pymysql://${DATABASE_USER}:${DATABASE_PASSWORD}@${MYSQL_HOST}:${MYSQL_PORT}/${DATABASE_NAME}
DATABASE_READ_URL=mysql+pymysql://${DATABASE_USER}:${DATABASE_PASSWORD}@${MYSQL_HOST}:${MYSQL_PORT}/${DATABASE_NAME}

# Mensageria
MESSAGING_PROVIDER=rabbitmq

RABBITMQ_HOST=127.0.0.1
RABBITMQ_PORT=5672
RABBITMQ_USERNAME=oci_pizza
RABBITMQ_PASSWORD=oci_pizza
QUEUE_NAME=notifications-queue

# OCI Queue
OCI_QUEUE_ID=

# JWT
JWT_KEY_PROVIDER=file
JWT_ISSUER=user-service
JWT_AUDIENCE=ocipizza
JWT_ACCESS_TOKEN_EXPIRATION_MINUTES=15
JWT_PRIVATE_KEY_PATH=secrets/jwt_private_key.pem
JWT_PUBLIC_KEY_PATH=secrets/jwt_public_key.pem
JWT_PRIVATE_KEY_SECRET_ID=

# Refresh token
REFRESH_TOKEN_EXPIRATION_DAYS=30

# Logging
LOG_LEVEL=INFO
OCI_LOG_ID=
EOF

else
    echo 'Arquivo .env já existe. Os valores atuais serão preservados.'
fi

# Acrescenta configurações ausentes de arquivos criados por versões anteriores.
ensure_env_variable 'APP_NAME' 'user-service'
ensure_env_variable 'APP_ENV' 'development'
ensure_env_variable 'DEBUG' 'true'
ensure_env_variable 'PERSISTENCE_PROVIDER' 'sqlalchemy'
ensure_env_variable 'DATABASE_WRITE_URL' "mysql+pymysql://${DATABASE_USER}:${DATABASE_PASSWORD}@${MYSQL_HOST}:${MYSQL_PORT}/${DATABASE_NAME}"
ensure_env_variable 'DATABASE_READ_URL' "mysql+pymysql://${DATABASE_USER}:${DATABASE_PASSWORD}@${MYSQL_HOST}:${MYSQL_PORT}/${DATABASE_NAME}"
ensure_env_variable 'MESSAGING_PROVIDER' 'rabbitmq'
ensure_env_variable 'QUEUE_NAME' 'notifications-queue'
ensure_env_variable 'RABBITMQ_HOST' '127.0.0.1'
ensure_env_variable 'RABBITMQ_PORT' '5672'
ensure_env_variable 'RABBITMQ_USERNAME' 'oci_pizza'
ensure_env_variable 'RABBITMQ_PASSWORD' 'oci_pizza'
ensure_env_variable 'OCI_QUEUE_ID' ''
ensure_env_variable 'OCI_REGION' 'sa-saopaulo-1'
ensure_env_variable 'OCI_AUTH_MODE' ''
ensure_env_variable 'OCI_CONFIG_FILE' ''
ensure_env_variable 'OCI_CONFIG_PROFILE' 'DEFAULT'
ensure_env_variable 'JWT_KEY_PROVIDER' 'file'
ensure_env_variable 'JWT_ISSUER' 'user-service'
ensure_env_variable 'JWT_AUDIENCE' 'ocipizza'
ensure_env_variable 'JWT_ACCESS_TOKEN_EXPIRATION_MINUTES' '15'
ensure_env_variable 'JWT_PRIVATE_KEY_PATH' 'secrets/jwt_private_key.pem'
ensure_env_variable 'JWT_PUBLIC_KEY_PATH' 'secrets/jwt_public_key.pem'
ensure_env_variable 'JWT_PRIVATE_KEY_SECRET_ID' ''
ensure_env_variable 'REFRESH_TOKEN_EXPIRATION_DAYS' '30'
ensure_env_variable 'LOG_LEVEL' 'INFO'
ensure_env_variable 'OCI_LOG_ID' ''

# Carregamento das variáveis do .env

echo "Carregando configurações do ambiente..."

set -a
source "$ENV_FILE"
set +a

for variable in "${!ENVIRONMENT_OVERRIDES[@]}"; do
    export "$variable=${ENVIRONMENT_OVERRIDES[$variable]}"
done

# Aplica os mesmos valores padrão utilizados pelo startdev.sh. As variáveis
# externas e os valores existentes no .env têm precedência.
export APP_NAME="${APP_NAME:-user-service}"
export APP_ENV="${APP_ENV:-development}"
export DEBUG="${DEBUG:-true}"
export LOG_LEVEL="${LOG_LEVEL:-INFO}"
export OCI_LOG_ID="${OCI_LOG_ID:-}"
export PERSISTENCE_PROVIDER="${PERSISTENCE_PROVIDER:-sqlalchemy}"
export DATABASE_WRITE_URL="${DATABASE_WRITE_URL:-mysql+pymysql://${DATABASE_USER}:${DATABASE_PASSWORD}@${MYSQL_HOST}:${MYSQL_PORT}/${DATABASE_NAME}}"
export DATABASE_READ_URL="${DATABASE_READ_URL:-$DATABASE_WRITE_URL}"
export MESSAGING_PROVIDER="${MESSAGING_PROVIDER:-rabbitmq}"
export QUEUE_NAME="${QUEUE_NAME:-notifications-queue}"
export RABBITMQ_HOST="${RABBITMQ_HOST:-127.0.0.1}"
export RABBITMQ_PORT="${RABBITMQ_PORT:-5672}"
export RABBITMQ_USERNAME="${RABBITMQ_USERNAME:-oci_pizza}"
export RABBITMQ_PASSWORD="${RABBITMQ_PASSWORD:-oci_pizza}"
export OCI_QUEUE_ID="${OCI_QUEUE_ID:-}"
export OCI_REGION="${OCI_REGION:-sa-saopaulo-1}"
export OCI_AUTH_MODE="${OCI_AUTH_MODE:-}"
export OCI_CONFIG_FILE="${OCI_CONFIG_FILE:-${HOME}/.oci/config}"
export OCI_CONFIG_PROFILE="${OCI_CONFIG_PROFILE:-DEFAULT}"
export JWT_KEY_PROVIDER="${JWT_KEY_PROVIDER:-file}"
export JWT_ISSUER="${JWT_ISSUER:-user-service}"
export JWT_AUDIENCE="${JWT_AUDIENCE:-ocipizza}"
export JWT_ACCESS_TOKEN_EXPIRATION_MINUTES="${JWT_ACCESS_TOKEN_EXPIRATION_MINUTES:-15}"
export JWT_PRIVATE_KEY_PATH="${JWT_PRIVATE_KEY_PATH:-secrets/jwt_private_key.pem}"
export JWT_PUBLIC_KEY_PATH="${JWT_PUBLIC_KEY_PATH:-secrets/jwt_public_key.pem}"
export JWT_PRIVATE_KEY_SECRET_ID="${JWT_PRIVATE_KEY_SECRET_ID:-}"
export REFRESH_TOKEN_EXPIRATION_DAYS="${REFRESH_TOKEN_EXPIRATION_DAYS:-30}"

# Verifica se os clientes do MySQL estão disponíveis.

if ! command -v mysql >/dev/null 2>&1; then
    echo 'Erro: cliente MySQL não foi encontrado.'
    exit 1
fi

if ! command -v mysqladmin >/dev/null 2>&1; then
    echo 'Erro: mysqladmin não foi encontrado.'
    exit 1
fi

display_step 'Aguardando o servidor MySQL ficar disponível'

until mysqladmin \
    -h "$MYSQL_HOST" \
    -P "$MYSQL_PORT" \
    -u "$MYSQL_ROOT_USER" \
    -p"$MYSQL_ROOT_PASSWORD" \
    ping \
    --silent
do
    echo 'MySQL ainda não está disponível.'
    sleep 2
done

echo 'MySQL disponível.'

# Configura o banco de dados utilizado pelo user-service.

mysql \
    -h "$MYSQL_HOST" \
    -P "$MYSQL_PORT" \
    -u "$MYSQL_ROOT_USER" \
    -p"$MYSQL_ROOT_PASSWORD" \
    -e "
        CREATE DATABASE IF NOT EXISTS ${DATABASE_NAME};

        CREATE USER IF NOT EXISTS
            '${DATABASE_USER}'@'%'
            IDENTIFIED BY '${DATABASE_PASSWORD}';

        GRANT ALL PRIVILEGES
            ON ${DATABASE_NAME}.*
            TO '${DATABASE_USER}'@'%';

        FLUSH PRIVILEGES;
    "

display_step 'Verificando a estrutura do Alembic'

if [ ! -f 'alembic.ini' ] || [ ! -f 'alembic/env.py' ]; then
    echo 'Estrutura do Alembic não encontrada.'
    echo 'Inicializando o Alembic...'

    rm -rf alembic
    rm -f alembic.ini

    alembic init alembic

    echo 'Configurando o ambiente do Alembic...'

    cat > alembic/env.py <<'PYTHON'
from logging.config import fileConfig

from sqlalchemy import engine_from_config
from sqlalchemy import pool

from alembic import context

from app.config.settings import settings

from app.repositories.orm.base import Base

#
# Os imports abaixo registram os modelos ORM no Base.metadata.
#
# O Alembic utiliza esses metadados durante o processo de autogenerate
# para comparar os modelos definidos pela aplicação com o schema atual
# existente no banco de dados.
#

from app.repositories.orm.user_orm import UserORM
from app.repositories.orm.user_email_confirmation_token_orm import UserEmailConfirmationTokenORM
from app.repositories.orm.user_password_reset_token_orm import UserPasswordResetTokenORM
from app.repositories.orm.user_refresh_token_orm import UserRefreshTokenORM
from app.repositories.orm.user_password_history_orm import UserPasswordHistoryORM
from app.repositories.orm.user_address_orm import UserAddressORM

config = context.config

if config.config_file_name is not None:
    fileConfig(config.config_file_name)


#
# Substitui a URL configurada no alembic.ini pela DATABASE_WRITE_URL. Migrations
# sempre são aplicadas no banco primário. O ConfigParser exige %% para
# representar o caractere % presente em credenciais codificadas para URL.
#

config.set_main_option(
    'sqlalchemy.url',
    settings.database_write_url.replace('%', '%%')
)

#
# Metadados utilizados pelo Alembic para detectar alterações
# nas tabelas durante o processo de autogenerate.
#
target_metadata = Base.metadata

def run_migrations_offline() -> None:
    """
    Executa migrations sem estabelecer uma conexão direta com o banco.
    """

    url = config.get_main_option('sqlalchemy.url')

    context.configure(
        url=url,
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={
            'paramstyle': 'named'
        },
    )

    with context.begin_transaction():
        context.run_migrations()

def run_migrations_online() -> None:
    """
    Executa migrations utilizando uma conexão com o banco de dados.
    """

    connectable = engine_from_config(
        config.get_section(
            config.config_ini_section,
            {}
        ),
        prefix='sqlalchemy.',
        poolclass=pool.NullPool
    )

    with connectable.connect() as connection:

        context.configure(
            connection=connection,
            target_metadata=target_metadata
        )

        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
PYTHON

else
    echo 'Estrutura do Alembic já existe.'
fi

display_step 'Verificando as migrations do Alembic'

if ! find alembic/versions -maxdepth 1 -type f -name '*.py' | grep -q .; then
    echo 'Nenhuma migration encontrada.'
    echo 'Gerando migration inicial do user-service...'

    alembic revision \
        --autogenerate \
        -m 'create initial user service tables'

else
    echo 'Migrations do Alembic já existem.'
fi

display_step 'Aplicando as migrations do banco de dados'

alembic upgrade head

display_step 'Criando os usuários do ambiente de demonstração'

python <<'PYTHON'

import uuid

from sqlalchemy import create_engine
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config.settings import settings

from app.repositories.orm.user_orm import UserORM
from app.repositories.orm.user_email_confirmation_token_orm import UserEmailConfirmationTokenORM
from app.repositories.orm.user_password_reset_token_orm import UserPasswordResetTokenORM
from app.repositories.orm.user_refresh_token_orm import UserRefreshTokenORM
from app.repositories.orm.user_password_history_orm import UserPasswordHistoryORM
from app.repositories.orm.user_address_orm import UserAddressORM

from app.services.user_password_service import UserPasswordService

from app.utils.utils import now_utc
from app.utils.utils import uuid_to_bin

#
# Usuários utilizados exclusivamente para demonstração e testes locais.
#
# Os UUIDs são fixos para permitir que outros exemplos e serviços façam
# referência aos mesmos usuários de maneira determinística.
#

DEMO_USERS = [
    {
        'id': uuid.UUID(
            '11111111-1111-4111-8111-111111111111'
        ),
        'full_name': 'Maria Oliveira',
        'email': 'maria.oliveira@example.com',
        'confirmed': True,
        'is_admin': False,
        'is_kitchen': False,
        'whatsapp': '11999999999',
        'password': 'DemoPassword123!'
    },
    {
        'id': uuid.UUID(
            '22222222-2222-4222-8222-222222222222'
        ),
        'full_name': 'Joao Silva',
        'email': 'joao.silva@example.com',
        'confirmed': False,
        'is_admin': False,
        'is_kitchen': False,
        'whatsapp': '11988888888',
        'password': 'DemoPassword123!'
    },
    {
        'id': uuid.UUID(
            '33333333-3333-4333-8333-333333333333'
        ),
        'full_name': 'Rita de Cássia',
        'email': 'rita.cassia@example.com',
        'confirmed': True,
        'is_admin': False,
        'is_kitchen': False,
        'whatsapp': '11977777777',
        'password': 'DemoPassword123!'
    }
]

ADMIN_USER = {
    'id': uuid.UUID('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
    'full_name': 'Administrador',
    'email': 'admin@ocipizza.com.br',
    'confirmed': True,
    'is_kitchen': False,
    'is_admin': True,
    'whatsapp': '11900030000',
    'password': 'AdminPassword123!'
}

KITCHEN_USERS = [
    {
        'id': uuid.UUID('2f4d7c8a-9b31-4e6f-8a25-1c7d93b5e402'),
        'full_name': 'Alice Picanha',
        'email': 'ali@ocipizza.com.br',
        'confirmed': True,
        'is_admin': False,
        'is_kitchen': True,
        'whatsapp': '11910000100',
        'password': 'KitchenPassword123!'
    },
    {
        'id': uuid.UUID('7a91d2e4-3c68-4f0b-b517-6e29a8c4d135'),
        'full_name': 'João Neto',
        'email': 'j.neto@ocipizza.com.br',
        'confirmed': False,
        'is_admin': False,
        'is_kitchen': True,
        'whatsapp': '11902000700',
        'password': 'KitchenPassword123!'        
    },
    {
        'id': uuid.UUID('c5e8031f-72a4-4d9c-91b6-8f3a25d7e640'),
        'full_name': 'Mali Camargo',
        'email': 'mali@ocipizza.com.br',
        'confirmed': True,
        'is_admin': False,
        'is_kitchen': True,
        'whatsapp': '11902026000',
        'password': 'KitchenPassword123!'        
    }
]

USERS_TO_SEED = [
    ADMIN_USER,
    *DEMO_USERS,
    *KITCHEN_USERS
]

#
# Cria uma conexão SQLAlchemy utilizando a mesma DATABASE_WRITE_URL
# configurada para a aplicação.
#
engine = create_engine(
    settings.database_write_url
)

#
# O serviço de senha é utilizado para garantir que nenhuma senha
# seja armazenada em texto puro no banco de dados.
#
password_service = UserPasswordService(
    user_repository=None,
    user_password_reset_token_repository=None,
    #user_password_history_repository=None,
    token_service=None,
    user_email_service=None,
    unit_of_work=None
)

with Session(engine) as session:
    current_group = None

    for seed_user in USERS_TO_SEED:

        if seed_user['is_admin']:
            group = 'Usuários administradores'
        elif seed_user['is_kitchen']:
            group = 'Usuários da cozinha'
        else:
            group = 'Usuários regulares'

        if group != current_group:
            print(f'\n{group}:')
            current_group = group

        #
        # Verifica se o usuário já existe.
        #
        # Isso torna o processo de seed idempotente e permite executar
        # o bootstrap novamente sem duplicar usuários.
        #

        existing_user = session.scalar(
            select(UserORM).where(
                UserORM.email == seed_user['email']
            )
        )

        password_display = (
            f" / {seed_user['password']}"
            if settings.app_env == 'development'
            else ''
        )

        if existing_user is not None:
            print(
                f"  - {seed_user['full_name']} / "
                f"{seed_user['email']}{password_display} (já existe)"
            )
            continue

        now = now_utc()

        #
        # Cria o objeto ORM utilizando o mesmo formato utilizado
        # normalmente pela camada de persistência da aplicação.
        #

        user = UserORM(
            id=uuid_to_bin(seed_user['id']),
            full_name=seed_user['full_name'],
            email=seed_user['email'],
            whatsapp=seed_user['whatsapp'],
            confirmed=seed_user['confirmed'],
            is_admin=seed_user['is_admin'],
            is_kitchen=seed_user['is_kitchen'],
            password_hash=password_service.hash_password(seed_user['password']),
            created_at=now,
            updated_at=now
        )

        session.add(user)

        print(
            f"  - {seed_user['full_name']} / "
            f"{seed_user['email']}{password_display}"
        )

    #
    # Confirma todas as inserções realizadas pelo processo de seed.
    #

    session.commit()
PYTHON

display_step 'Bootstrap do user-service concluído com sucesso'

exit 0
