#
# config/settings.py
#

from functools import lru_cache
from typing import Literal

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """
    Configurações utilizadas pelo pizza-service.
    """

    model_config = SettingsConfigDict(
        env_file='.env',
        env_file_encoding='utf-8',
        env_ignore_empty=True,
        extra='ignore',
    )

    app_name: str = 'pizza-service'

    # Define o ambiente de execução da aplicação.
    # Por padrão, utiliza "production" para priorizar 
    # configurações de segurança.
    app_env: Literal[
        'development', 
        'production'
    ] = 'production'

    # Região opcional para desenvolvimento local. Em execução na OCI,
    # será identificado automaticamente a região do ambiente.
    oci_region: str | None = None

    # Provider de persistência.
    # TODO: Implementar suporte ao MySQL neste serviço.
    persistence_provider: Literal['nosql', 'sqlalchemy'] = 'nosql'

    # Oracle NoSQL
    nosql_provider: Literal['local', 'oci'] = 'oci'
    nosql_table_name: str = 'pizzas'
    nosql_endpoint: str | None = None
    nosql_compartment_id: str | None = None

    # SQLAlchemy
    #   URL de conexão com o MySQL primário, utilizada para escrita
    #   e leituras que exigem consistência imediata.
    database_write_url: str | None = None

    # SQLAlchemy
    #   URL de conexão com o MySQL regional, utilizada para leituras
    #   que toleram consistência eventual.
    database_read_url: str | None = None

    # Timeout padrão utilizado nas chamadas HTTP realizadas 
    # aos microserviços.
    http_client_timeout: float = 10.0

    # JWT
    jwt_issuer: str = 'user-service'
    jwt_audience: str = 'ocipizza'
    jwt_jwks_url: str

    # Object Storage
    objectstorage_provider: Literal['minio', 'oci'] = 'oci'

    # Região primária do Object Storage utilizada para operações de escrita.
    objectstorage_write_region: str | None = None
    
    # Object Storage Bucket para as imagens das pizzas.
    objectstorage_bucket: str = 'pizza-images'
    
    # Credenciais do Object Storage utilizadas apenas no ambiente 
    # de desenvolvimento.
    objectstorage_endpoint: str | None = None
    objectstorage_access_key: str | None = None
    objectstorage_secret_key: str | None = None

    # Logging
    debug: bool = False
    log_level: str = 'INFO'
    oci_log_id: str | None = None

    # Define o método de autenticação utilizado para acessar os serviços OCI:
    #   None: desabilita a autenticação OCI, permitindo o uso de serviços locais.
    #   "config_file": utiliza as credenciais configuradas na máquina de desenvolvimento.
    #   "instance_principal": utiliza a identidade de uma instância Compute.
    #   "resource_principal": utiliza a identidade do recurso OCI, como Container Instances.
    #   "workload_identity": utiliza a identidade do workload executado no OKE.
    oci_auth_mode: Literal[
        'config_file',
        'instance_principal',
        'resource_principal',
        'workload_identity'
    ] | None = None

    # Caminho do arquivo de configuração e profile usados para
    # autenticação nos serviços do OCI.
    oci_config_file: str | None = None
    oci_config_profile: str = 'DEFAULT'
    
@lru_cache
def get_settings() -> Settings:
    return Settings()

settings = get_settings()
