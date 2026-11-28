#
# services/user_address_query_service.py
#

from uuid import UUID

from fastapi import Depends

from app.dependencies.database import get_read_user_address_repository
from app.exceptions.user_address_exceptions import UserAddressNotFoundError
from app.models.user_address import UserAddress
from app.repositories.user_address_repository import UserAddressRepository


class UserAddressQueryService:
    """
    Serviço responsável pelas consultas de endereços dos usuários.

    Esta camada concentra os casos de uso exclusivamente de leitura e utiliza
    o banco secundário regional. Como a replicação a partir do banco primário
    é assíncrona, os resultados possuem consistência eventual e podem não
    refletir imediatamente uma escrita recente.
    """

    def __init__(self,
                 user_address_repository: UserAddressRepository) -> None:
        """
        Inicializa o serviço de consultas de endereços.

        Args:
            user_address_repository: Repositório regional utilizado nas
                consultas.
        """

        self.user_address_repository = user_address_repository

    def get_by_user_id(self, user_id: UUID) -> list[UserAddress]:
        """
        Retorna todos os endereços cadastrados pelo usuário.

        Args:
            user_id: Identificador único do usuário.

        Returns:
            Lista contendo os endereços cadastrados pelo usuário.
        """

        return self.user_address_repository.get_by_user_id(user_id)

    def get_by_id(self,
                  address_id: UUID,
                  user_id: UUID) -> UserAddress:
        """
        Retorna um endereço pertencente ao usuário.

        Args:
            address_id: Identificador único do endereço.
            user_id: Identificador único do usuário proprietário do endereço.

        Returns:
            Endereço encontrado.

        Raises:
            UserAddressNotFoundError: Quando o endereço não existir ou não
                pertencer ao usuário.
        """

        address = self.user_address_repository.get_by_id_and_user_id(
            address_id,
            user_id
        )

        if address is None:
            raise UserAddressNotFoundError('User address not found.')

        return address


def get_user_address_query_service(
    user_address_repository: UserAddressRepository = Depends(
        get_read_user_address_repository
    )
) -> UserAddressQueryService:
    """
    Monta o serviço conectado ao banco regional de leitura.

    Args:
        user_address_repository: Repositório conectado ao banco regional de
            leitura.

    Returns:
        Instância de `UserAddressQueryService` para consultas de endereços.
    """

    return UserAddressQueryService(
        user_address_repository=user_address_repository
    )
