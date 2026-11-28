#
# services/pizza_query_service.py
#

# As consultas utilizam os recursos regionais de leitura. Como a replicação
# entre regiões é assíncrona, os resultados possuem consistência eventual e
# podem não refletir imediatamente uma escrita realizada na região primária.

from uuid import UUID

from fastapi import Depends

from app.dependencies.database import get_pizza_repository

from app.exceptions.pizza_exception import (
    PizzaNotFoundError,
    PizzaQueryError
)

from app.models.pizza import Pizza
from app.repositories.pizza_repository import PizzaRepository
from app.schemas.pizza_schema import PizzaCategory

from app.services.objectstorage_read_service import (
    ObjectStorageReadService,
    get_objectstorage_read_service
)


class PizzaQueryService:
    """Serviço responsável pelas consultas do catálogo de pizzas."""

    def __init__(self,
                 pizza_repository: PizzaRepository,
                 objectstorage_read_service: ObjectStorageReadService) -> None:
        """
        Inicializa o serviço de consultas do catálogo.

        Args:
            pizza_repository: Repositório regional utilizado nas consultas.
            objectstorage_read_service: Serviço utilizado para leitura das
                imagens.
        """

        self.pizza_repository = pizza_repository
        self.objectstorage_read_service = objectstorage_read_service

    def get_all(self,
                category: PizzaCategory | None = None,
                available: bool | None = None,
                limit: int = 10,
                offset: int = 0) -> list[Pizza]:
        """
        Retorna as pizzas de acordo com os filtros informados.

        Args:
            category: Categoria utilizada para filtrar as pizzas.
            available: Filtra as pizzas pela disponibilidade.
            limit: Quantidade máxima de pizzas retornadas.
            offset: Quantidade de registros ignorados antes do retorno.

        Returns:
            Lista de pizzas encontradas.

        Raises:
            PizzaQueryError: Caso ocorra uma falha durante a consulta.
        """

        try:
            return self.pizza_repository.get_all(
                category=category,
                available=available,
                limit=limit,
                offset=offset
            )
        except Exception as ex:
            raise PizzaQueryError('Error retrieving pizzas.') from ex

    def get_by_id(self, pizza_id: UUID) -> Pizza:
        """
        Retorna uma pizza pelo identificador.

        Args:
            pizza_id: Identificador UUID da pizza.

        Returns:
            Pizza encontrada.

        Raises:
            PizzaNotFoundError: Caso a pizza não seja encontrada.
            PizzaQueryError: Caso ocorra uma falha durante a consulta.
        """

        try:
            pizza = self.pizza_repository.get_by_id(pizza_id)
        except Exception as ex:
            raise PizzaQueryError('Error retrieving pizza.') from ex

        if pizza is None:
            raise PizzaNotFoundError('Pizza not found.')

        return pizza

    def get_image(self, pizza_id: UUID) -> tuple[bytes, str]:
        """
        Retorna a imagem associada à pizza.

        Args:
            pizza_id: Identificador UUID da pizza.

        Returns:
            Conteúdo binário da imagem e seu tipo MIME.

        Raises:
            PizzaNotFoundError: Caso a pizza não seja encontrada.
            PizzaQueryError: Caso a imagem não possa ser consultada.
        """

        pizza = self.get_by_id(pizza_id)

        try:
            return self.objectstorage_read_service.get_object(
                pizza.image_name
            )
        except Exception as ex:
            raise PizzaQueryError('Error retrieving pizza image.') from ex


def get_pizza_query_service(
    pizza_repository: PizzaRepository = Depends(
        get_pizza_repository
    ),
    objectstorage_read_service: ObjectStorageReadService = Depends(
        get_objectstorage_read_service
    ),
) -> PizzaQueryService:
    """
    Monta o serviço conectado aos recursos regionais de leitura.

    Args:
        pizza_repository: Repositório regional utilizado nas consultas.
        objectstorage_read_service: Serviço regional de leitura das imagens.

    Returns:
        Instância de `PizzaQueryService` para consultas do catálogo.
    """

    return PizzaQueryService(
        pizza_repository=pizza_repository,
        objectstorage_read_service=objectstorage_read_service
    )
