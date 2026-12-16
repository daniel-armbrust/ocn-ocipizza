#!/bin/bash

# Orquestra o bootstrap único do banco do user-service.

set -euo pipefail

VENV_DIR='.venv'
ENV_FILE='.env'

# Exibe uma etapa do bootstrap.
display_step() {
    printf '\n################################################################\n'
    printf '# %-60s #\n' "$1"
    printf '################################################################\n\n'
}

# Carrega o arquivo usado somente pela execução local.
load_config() {
    if [ -n "${MYSQL_ADMIN_CREDENTIALS_SECRET_ID:-}" ] || \
        [ -n "${DATABASE_CREDENTIALS_SECRET_ID:-}" ]; then
        return
    fi

    if [ ! -f "$ENV_FILE" ]; then
        cp .env.example "$ENV_FILE"
    fi

    set -a
    source "$ENV_FILE"
    set +a
}

# Cria as chaves JWT quando o provider local é utilizado.
ensure_jwt_keys() {
    if [ "${JWT_KEY_PROVIDER:-file}" != 'file' ]; then
        return
    fi

    mkdir -p secrets

    if [ ! -f secrets/jwt_private_key.pem ]; then
        openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 \
            -out secrets/jwt_private_key.pem
    fi

    if [ ! -f secrets/jwt_public_key.pem ]; then
        openssl pkey -in secrets/jwt_private_key.pem -pubout \
            -out secrets/jwt_public_key.pem
    fi

    chmod 600 secrets/jwt_private_key.pem
    chmod 644 secrets/jwt_public_key.pem
}

display_step 'Iniciando o bootstrap do user-service'

test -f requirements.txt
test -f alembic.ini
test -f alembic/env.py

load_config

if [ ! -d "$VENV_DIR" ]; then
    python3.11 -m venv "$VENV_DIR"
fi

source "$VENV_DIR/bin/activate"
python -m pip install --no-cache-dir -r requirements.txt

ensure_jwt_keys

display_step 'Preparando banco e usuários do user-service'
python <<'PYTHON'
"""Aplica migrations e cria os usuários iniciais do user-service."""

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
from sqlalchemy.engine import make_url
from sqlalchemy.orm import Session


USERS = (
    ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'Administrador', 'admin@ocipizza.com.br', '11900030000', True, True, False, 'AdminPassword123!'),
    ('11111111-1111-4111-8111-111111111111', 'Maria Oliveira', 'maria.oliveira@example.com', '11999999999', True, False, False, 'DemoPassword123!'),
    ('22222222-2222-4222-8222-222222222222', 'Joao Silva', 'joao.silva@example.com', '11988888888', False, False, False, 'DemoPassword123!'),
    ('33333333-3333-4333-8333-333333333333', 'Rita de Cássia', 'rita.cassia@example.com', '11977777777', True, False, False, 'DemoPassword123!'),
    ('2f4d7c8a-9b31-4e6f-8a25-1c7d93b5e402', 'Alice Picanha', 'ali@ocipizza.com.br', '11910000100', True, False, True, 'KitchenPassword123!'),
    ('7a91d2e4-3c68-4f0b-b517-6e29a8c4d135', 'João Neto', 'j.neto@ocipizza.com.br', '11902000700', False, False, True, 'KitchenPassword123!'),
    ('c5e8031f-72a4-4d9c-91b6-8f3a25d7e640', 'Mali Camargo', 'mali@ocipizza.com.br', '11902026000', True, False, True, 'KitchenPassword123!'),
)


def read_secret(client, secret_id):
    """Recupera credenciais JSON do OCI Vault."""
    bundle = client.get_secret_bundle(secret_id=secret_id, stage='CURRENT')
    
    content = base64.b64decode(
        bundle.data.secret_bundle_content.content
    ).decode('utf-8')
    
    credentials = json.loads(content)

    if not credentials.get('username') or not credentials.get('password'):
        raise ValueError(f'Secret {secret_id} não contém credenciais válidas.')

    return credentials


def configure_oci_database(admin_secret_id, database_secret_id):
    """Prepara o MySQL OCI e retorna sua URL SQLAlchemy."""

    signer = oci.auth.signers.get_resource_principals_signer()

    client = oci.secrets.SecretsClient(
        config={'region': signer.region},
        signer=signer,
    )

    admin = read_secret(client, admin_secret_id)
    database = read_secret(client, database_secret_id)
    host = os.getenv('DATABASE_HOST', 'mysql-write.ocipizza.internal')
    port = int(os.getenv('DATABASE_PORT', '3306'))
    name = os.getenv('DATABASE_NAME', 'users')
    username = database['username']

    if not re.fullmatch(r'[a-z][a-z0-9_]{0,63}', name):
        raise ValueError('DATABASE_NAME contém caracteres inválidos.')
   
    if not re.fullmatch(r'[a-z][a-z0-9_]{0,31}', username):
        raise ValueError('Username do banco contém caracteres inválidos.')

    tls = ssl.create_default_context()
    tls.check_hostname = False
    tls.verify_mode = ssl.CERT_NONE

    connection = pymysql.connect(
        host=host,
        port=port,
        user=admin['username'],
        password=admin['password'],
        charset='utf8mb4',
        connect_timeout=15,
        ssl=tls,
    )

    try:
        with connection.cursor() as cursor:
            cursor.execute(
                f'CREATE DATABASE IF NOT EXISTS `{name}` '
                'CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci'
            )

            cursor.execute(
                f"CREATE USER IF NOT EXISTS '{username}'@'%%' "
                'IDENTIFIED BY %s',
                (database['password'],),
            )

            cursor.execute(
                f"ALTER USER '{username}'@'%%' IDENTIFIED BY %s",
                (database['password'],),
            )

            cursor.execute(
                f"GRANT ALL PRIVILEGES ON `{name}`.* TO '{username}'@'%'"
            )

        connection.commit()
    finally:
        connection.close()

    return (
        'mysql+pymysql://'
        f"{quote_plus(username)}:{quote_plus(database['password'])}@"
        f'{host}:{port}/{name}?ssl_verify_cert=false'
    )


def configure_local_database(url):
    """Cria o schema e o usuário esperados pelo Docker Compose."""
    parsed_url = make_url(url)
    name = parsed_url.database
    username = parsed_url.username
    password = parsed_url.password

    if not name or not username or password is None:
        raise ValueError('DATABASE_WRITE_URL local está incompleta.')
    
    if not re.fullmatch(r'[a-z][a-z0-9_]{0,63}', name):
        raise ValueError('Nome do banco local contém caracteres inválidos.')
    
    if not re.fullmatch(r'[a-z][a-z0-9_]{0,31}', username):
        raise ValueError('Usuário do banco local contém caracteres inválidos.')

    connection = pymysql.connect(
        host=parsed_url.host or '127.0.0.1',
        port=parsed_url.port or 3306,
        user=os.getenv('MYSQL_ROOT_USER', 'root'),
        password=os.getenv('MYSQL_ROOT_PASSWORD', 'root'),
        charset='utf8mb4',
        connect_timeout=15,
    )

    try:
        with connection.cursor() as cursor:
            cursor.execute(
                f'CREATE DATABASE IF NOT EXISTS `{name}` '
                'CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci'
            )

            cursor.execute(
                f"CREATE USER IF NOT EXISTS '{username}'@'%%' "
                'IDENTIFIED BY %s',
                (password,),
            )

            cursor.execute(
                f"ALTER USER '{username}'@'%%' IDENTIFIED BY %s",
                (password,),
            )

            cursor.execute(
                f"GRANT ALL PRIVILEGES ON `{name}`.* TO '{username}'@'%'"
            )
        connection.commit()
    finally:
        connection.close()

    return url


def database_url():
    """Seleciona a conexão configurada sem depender de APP_ENV."""
    admin_secret = os.getenv('MYSQL_ADMIN_CREDENTIALS_SECRET_ID')
    database_secret = os.getenv('DATABASE_CREDENTIALS_SECRET_ID')

    if admin_secret or database_secret:
        if not admin_secret or not database_secret:
            raise ValueError('Os dois Secrets de credenciais são obrigatórios.')
        return configure_oci_database(admin_secret, database_secret)

    return configure_local_database(
        os.getenv(
            'DATABASE_WRITE_URL',
            'mysql+pymysql://user_service:user_service@127.0.0.1:13306/users',
        )
    )


def main():
    """Executa migrations e o seed idempotente."""
    url = database_url()
    os.environ['DATABASE_WRITE_URL'] = url
    os.environ.setdefault('DATABASE_READ_URL', url)
    os.environ.setdefault('PERSISTENCE_PROVIDER', 'sqlalchemy')
    os.environ.setdefault('MESSAGING_PROVIDER', 'rabbitmq')
    os.environ.setdefault('JWT_KEY_PROVIDER', 'file')

    from app.repositories.orm.user_orm import UserORM
    from app.services.user_password_service import UserPasswordService
    from app.utils.utils import now_utc, uuid_to_bin

    command.upgrade(Config('alembic.ini'), 'head')

    password_service = UserPasswordService(
        user_repository=None,
        user_password_reset_token_repository=None,
        token_service=None,
        user_email_service=None,
        unit_of_work=None,
    )

    with Session(create_engine(url)) as session:
        for user in USERS:
            user_id, name, email, phone, confirmed, admin, kitchen, password = user
            if session.scalar(select(UserORM).where(UserORM.email == email)):
                print(f'Usuário {email} já existe.')
                continue

            now = now_utc()

            session.add(UserORM(
                id=uuid_to_bin(uuid.UUID(user_id)),
                full_name=name,
                email=email,
                whatsapp=phone,
                confirmed=confirmed,
                is_admin=admin,
                is_kitchen=kitchen,
                password_hash=password_service.hash_password(password),
                created_at=now,
                updated_at=now,
            ))
            print(f'Usuário {email} preparado para criação.')

        session.commit()


if __name__ == '__main__':
    main()

PYTHON

display_step 'Bootstrap do user-service concluído com sucesso'
