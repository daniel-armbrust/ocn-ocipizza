#
# app/config/settings.py
#

from functools import lru_cache
from typing import Literal

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """
    Configurações utilizadas pela Function certificate-renewer.
    """

    model_config = SettingsConfigDict(
            env_file='.env',
            env_file_encoding='utf-8',
            extra='ignore'
    )

    # Nome usado para identificar a Function nos logs e respostas.
    function_name: str = 'certificate-renewer'

    # Ambiente da Function: development usa staging do Let's Encrypt e
    # production usa o ambiente de produção do Let's Encrypt.
    function_env: Literal[
        'development',
        'production'
    ] = 'production'

    # OCID do compartment que contém os recursos administrados pela Function.
    oci_compartment_id: str

    # OCID da zona DNS pública que receberá o challenge ACME DNS-01.
    oci_dns_zone_id: str

    # Nome do certificado importado no OCI Certificates.
    oci_certificate_name: str = 'ocipizza-public-tls'

    # OCID do Secret no OCI Vault que armazena a conta ACME.
    oci_acme_account_secret_id: str

    # Domínios incluídos no certificado (o primeiro será o Common Name).
    certificate_domains: list[str]

    # E-mail de contato utilizado para registrar a conta ACME.
    acme_email: str

    # Endpoint do diretório ACME; utiliza o staging do Let's Encrypt por padrão.
    acme_directory_url: str = (
        'https://acme-staging-v02.api.letsencrypt.org/directory'
    )

    # Quantidade mínima de dias restantes para iniciar uma renovação.
    renew_before_days: int = 30

    # TTL, em segundos, aplicado ao registro TXT temporário do challenge.
    dns_ttl_seconds: int = 60

    # Tempo máximo, em segundos, para aguardar a propagação do registro TXT.
    dns_propagation_timeout_seconds: int = 300

    # Intervalo, em segundos, entre as consultas de propagação DNS.
    dns_propagation_interval_seconds: int = 10

    # Nível mínimo dos eventos registrados pela Function.
    log_level: str = 'INFO'


@lru_cache
def get_settings() -> Settings:
    """Carrega e reutiliza as configurações durante a execução."""

    return Settings()


# Instância compartilhada das configurações validadas pelo Pydantic.
settings = get_settings()
