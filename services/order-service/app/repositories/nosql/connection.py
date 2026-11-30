#
# repositories/nosql/connection.py
#

import logging
from collections.abc import Generator

from borneo import NoSQLHandle, NoSQLHandleConfig
from borneo.kv import StoreAccessTokenProvider

from app.config.settings import settings

from app.dependencies.nosql_oci_credentials import get_nosql_oci_credentials

logger = logging.getLogger(__name__)


def get_nosql_handle() -> Generator[NoSQLHandle | None, None, None]:
    """
    Fornece um handle compartilhado para acesso ao Oracle NoSQL.

    Yields:
        Handle configurado quando o provider for NoSQL. Para providers
        diferentes, retorna None sem abrir uma conexão.

    Raises:
        ValueError: Caso alguma configuração obrigatória não esteja
            definida.
    """

    if settings.persistence_provider != 'nosql':
        yield None
        return

    handle = create_nosql_handle()

    try:
        yield handle
    finally:
        handle.close()


def get_write_nosql_handle() -> Generator[NoSQLHandle | None, None, None]:
    """
    Fornece um handle direcionado à região única de escrita.

    Yields:
        Handle configurado para `ORDER_WRITE_REGION` quando o provider for
        OCI NoSQL. No ambiente local, utiliza o mesmo endpoint das leituras.
    """

    if settings.persistence_provider != 'nosql':
        yield None
        return

    handle = create_nosql_handle(
        region=settings.order_write_region
    )

    try:
        yield handle
    finally:
        handle.close()


def create_nosql_handle(region: str | None = None) -> NoSQLHandle:
    """
    Cria um handle Oracle NoSQL para uso fora da injeção do FastAPI.

    O backend utilizado é definido pelo provider NoSQL configurado.
    Quando utilizado o OCI NoSQL Database Cloud Service, a estratégia
    de autenticação é definida separadamente.

    Returns:
        Handle configurado para acesso ao Oracle NoSQL.

    Raises:
        ValueError: Caso alguma configuração obrigatória não esteja
            definida.
    """

    if settings.nosql_provider == 'local':
        return _create_local_nosql_handle()
    
    if settings.nosql_provider == 'oci':
        return _create_oci_nosql_handle(region=region)
    
    raise ValueError(
        f'Unsupported NoSQL provider: {settings.nosql_provider}'
    )


def _create_local_nosql_handle() -> NoSQLHandle:
    """
    Cria um handle para acesso ao Oracle NoSQL executado localmente.

    Returns:
        Handle configurado para acesso ao Oracle NoSQL local.

    Raises:
        ValueError: Caso o endpoint do Oracle NoSQL não esteja definido.
    """

    if not settings.nosql_endpoint:
        raise ValueError(
            'NOSQL_ENDPOINT is required when NOSQL_PROVIDER is local.'
        )

    authorization_provider = StoreAccessTokenProvider()

    config = NoSQLHandleConfig(
        settings.nosql_endpoint
    ).set_authorization_provider(
        authorization_provider
    )

    config.set_logger(
        logging.getLogger('borneo')
    )

    return NoSQLHandle(config)


def _create_oci_nosql_handle(region: str | None = None) -> NoSQLHandle:
    """
    Cria um handle para acesso ao Oracle NoSQL Database Cloud Service.

    Returns:
        Handle configurado para acesso ao OCI NoSQL.

    Raises:
        ValueError: Caso alguma configuração obrigatória não esteja
            definida ou o modo de autenticação não seja suportado.
    """

    authorization_provider, target_region = (
        get_nosql_oci_credentials(region=region)
    )

    if not settings.nosql_compartment_id:
        raise ValueError(
            'NOSQL_COMPARTMENT_ID is required when '
            'NOSQL_PROVIDER is oci.'
        )

    config = (
        NoSQLHandleConfig(target_region)
        .set_authorization_provider(authorization_provider)
        .set_default_compartment(settings.nosql_compartment_id)
    )

    config.set_logger(
        logging.getLogger('borneo')
    )

    return NoSQLHandle(config)
