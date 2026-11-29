#
# dependencies/database.py
#

from borneo import NoSQLHandle
from fastapi import Depends

from app.config.settings import settings

from app.repositories.nosql.connection import get_nosql_handle

from app.repositories.unit_of_work import UnitOfWork
from app.repositories.nosql.nosql_unit_of_work import NosqlNoOpUnitOfWork

from app.repositories.delivery_area_repository import DeliveryAreaRepository
from app.repositories.nosql.nosql_delivery_area_repository import (
    NosqlDeliveryAreaRepository
)


def get_unit_of_work() -> UnitOfWork:
    """
    Monta a unidade de trabalho de acordo com o provider
    de persistência.

    Returns:
        Unidade de trabalho NoSQL sem transação explícita.

    Raises:
        RuntimeError: Caso o provider configurado não seja suportado.
    """

    if settings.persistence_provider == 'nosql':
        return NosqlNoOpUnitOfWork()

    raise RuntimeError(
        'Unsupported persistence provider: '
        f'{settings.persistence_provider}'
    )


def get_delivery_area_repository(
    handle: NoSQLHandle = Depends(get_nosql_handle)
) -> DeliveryAreaRepository:
    """
    Fornece o repositório correspondente ao provider configurado.

    Args:
        handle: Handle regional do Oracle NoSQL compartilhado pela requisição.

    Returns:
        Repositório de áreas de entrega configurado para a requisição atual.

    Raises:
        RuntimeError: Quando o provider configurado não for suportado.
    """

    if settings.persistence_provider == 'nosql':
        return NosqlDeliveryAreaRepository(
            handle=handle,
            table_name=settings.nosql_table_name
        )

    raise RuntimeError(
        'Unsupported persistence provider: '
        f'{settings.persistence_provider}'
    )
