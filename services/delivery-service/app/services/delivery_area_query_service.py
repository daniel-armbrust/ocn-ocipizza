#
# services/delivery_area_query_service.py
#

from uuid import UUID

from fastapi import Depends

from app.dependencies.database import get_delivery_area_repository
from app.models.delivery_area import DeliveryArea
from app.repositories.delivery_area_repository import DeliveryAreaRepository
from app.utils.utils import normalize_zip_code


class DeliveryAreaQueryService:
    """
    Serviço responsável pelas consultas de áreas de entrega.

    As consultas utilizam a réplica Global Active do OCI NoSQL na região em
    que o serviço está executando. Como a replicação entre regiões é
    assíncrona, os resultados possuem consistência eventual e podem não
    refletir imediatamente uma alteração realizada em outra região.
    """

    def __init__(self,
                 delivery_area_repository: DeliveryAreaRepository) -> None:
        """
        Inicializa o serviço de consultas de áreas de entrega.

        Args:
            delivery_area_repository: Repositório conectado à réplica NoSQL
                da região atual.
        """

        self.delivery_area_repository = delivery_area_repository

    def get_by_zip_code(self, zip_code: str) -> DeliveryArea | None:
        """
        Busca uma área de entrega ativa correspondente ao CEP informado.

        Args:
            zip_code: CEP utilizado para localizar uma área de entrega.

        Returns:
            Área de entrega correspondente ou `None` quando não existir.

        Raises:
            ValueError: Quando o CEP informado possui formato inválido.
        """

        normalized_zip_code = normalize_zip_code(zip_code)

        return self.delivery_area_repository.get_by_zip_code(
            normalized_zip_code
        )

    def get_by_id(self, delivery_area_id: UUID) -> DeliveryArea | None:
        """
        Busca uma área de entrega pelo identificador.

        Args:
            delivery_area_id: Identificador da área de entrega.

        Returns:
            Área de entrega encontrada ou `None` quando não existir.
        """

        return self.delivery_area_repository.get_by_id(delivery_area_id)

    def get_all(self,
                active: bool | None = None,
                limit: int = 10,
                offset: int = 0) -> list[DeliveryArea]:
        """
        Retorna as áreas de entrega cadastradas.

        Args:
            active: Filtra as áreas pelo estado ativo ou inativo.
            limit: Quantidade máxima de registros retornados.
            offset: Quantidade de registros ignorados antes do retorno.

        Returns:
            Lista contendo as áreas de entrega encontradas.
        """

        return self.delivery_area_repository.get_all(
            active=active,
            limit=limit,
            offset=offset,
        )


def get_delivery_area_query_service(
    delivery_area_repository: DeliveryAreaRepository = Depends(
        get_delivery_area_repository
    ),
) -> DeliveryAreaQueryService:
    """
    Monta o serviço conectado à réplica NoSQL da região atual.

    Args:
        delivery_area_repository: Repositório regional de áreas de entrega.

    Returns:
        Serviço configurado para as consultas de áreas de entrega.
    """

    return DeliveryAreaQueryService(
        delivery_area_repository=delivery_area_repository
    )
