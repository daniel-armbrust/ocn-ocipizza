#
# config/settings.py
#

from functools import lru_cache
from typing import Literal

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """
    Configurações utilizadas pelo admin-service.
    """

    model_config = SettingsConfigDict(
        env_file='.env',
        env_file_encoding='utf-8',
        extra='ignore'
    )

    app_name: str = 'admin-service'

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

    # Nome do cookie utilizado para identificar a sessão 
    # administrativa. 
    session_cookie_name: str = 'admocpssid'

    # Tempo de vida da sessão administrativa, em segundos. 
    session_ttl: int = 3600

    # Chaves utilizadas pelas sessões internas e pela proteção CSRF
    # mantidas pelo admin-service.
    session_secret_key: str
    csrf_secret_key: str

    # Persistência
    persistence_provider: Literal['redis'] = 'redis'

    # Redis
    redis_endpoint: str
    redis_user: str | None = None
    redis_password: str | None = None

    # Tempo máximo para estabelecer conexão com o Redis, em segundos.
    redis_connect_timeout: float = 3.0

    # Tempo máximo de espera por uma resposta do Redis, em segundos.
    redis_socket_timeout: float = 3.0

    # URL dos serviços acessados pelo admin-service.
    pizza_service_url: str
    user_service_url: str
    delivery_service_url: str
    order_service_url: str
    
    # Timeout padrão utilizado nas chamadas HTTP realizadas 
    # aos microserviços.
    http_client_timeout: float = 10.0

    # JWT
    jwt_issuer: str = 'user-service'
    jwt_audience: str = 'ocipizza'
    jwt_jwks_url: str

    # Object Storage
    objectstorage_endpoint: str
    objectstorage_namespace: str | None = None 
    
    # Credenciais do Object Storage utilizadas apenas no ambiente 
    # de desenvolvimento.
    objectstorage_access_key: str | None = None
    objectstorage_secret_key: str | None = None

    # Object Storage Bucket para as imagens das pizzas.
    pizza_images_objectstorage_bucket: str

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
