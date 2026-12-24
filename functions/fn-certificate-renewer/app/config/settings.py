#
# app/config/settings.py
#

from functools import lru_cache
from typing import Literal

from pydantic import AnyHttpUrl, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """
    Configurações utilizadas pela Function fn-certificate-renewer.
    """

    model_config = SettingsConfigDict(
        env_file='.env',
        env_file_encoding='utf-8',
        extra='ignore'
    )

    # Nome usado para identificar a Function nos logs e respostas.
    function_name: str = 'fn-certificate-renewer'

    # Ambiente ACME usado pela Function: staging valida o fluxo sem emitir um
    # certificado confiável; production emite certificados públicos válidos.
    function_env: Literal[
        'staging',
        'production'
    ] = 'staging'

    # OCID do compartment que contém os recursos administrados pela Function.
    oci_compartment_id: str

    # OCID da zona DNS pública que receberá o challenge ACME DNS-01.
    oci_dns_zone_id: str

    # Nome do certificado importado no OCI Certificates.
    oci_certificate_name: str = 'ocipizza-public-tls'

    # Nome do certificado equivalente mantido na segunda região.
    oci_secondary_certificate_name: str

    # Região do certificado equivalente mantido pela mesma Function.
    oci_secondary_region: str

    # OCID do Secret no OCI Vault que armazena a conta ACME.
    oci_acme_account_secret_id: str

    # Nome DNS completo protegido pelo certificado TLS.
    certificate_domain: str = 'www.ocipizza.com.br'

    # E-mail de contato utilizado para registrar a conta ACME.
    acme_email: str

    # Endpoint do diretório ACME; quando omitido, acompanha function_env e usa
    # o endpoint oficial de staging ou production do Let's Encrypt.
    acme_directory_url: AnyHttpUrl | None = None

    # Quantidade mínima de dias restantes para iniciar uma renovação.
    renew_before_days: int = 5

    # TTL, em segundos, aplicado ao registro TXT temporário do challenge.
    dns_ttl_seconds: int = 5

    # Tempo máximo, em segundos, para aguardar a propagação do registro TXT.
    dns_propagation_timeout_seconds: int = 120

    # Intervalo, em segundos, entre as consultas de propagação DNS.
    dns_propagation_interval_seconds: int = 10

    # Resolvers públicos usados para confirmar a visibilidade do TXT na
    # Internet.
    dns_resolver_nameservers: list[str] = ['8.8.8.8', '1.1.1.1']

    # Nível mínimo dos eventos registrados pela Function.
    log_level: str = 'INFO'

    @model_validator(mode='after')
    def configure_acme_directory_url(self) -> 'Settings':
        """Seleciona o diretório ACME correspondente ao ambiente configurado."""

        if self.acme_directory_url is None:
            directory_url = (
                'https://acme-v02.api.letsencrypt.org/directory'
                if self.function_env == 'production'
                else 'https://acme-staging-v02.api.letsencrypt.org/directory'
            )

            self.acme_directory_url = AnyHttpUrl(directory_url)

        return self


@lru_cache
def get_settings() -> Settings:
    """Carrega e reutiliza as configurações durante a execução."""

    return Settings()
