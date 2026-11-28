#
# services/user_query_service.py
#

from uuid import UUID

from fastapi import Depends

from app.dependencies.database import get_read_user_repository
from app.exceptions.user_exceptions import UserNotFoundError, UserQueryError
from app.models.user import User
from app.repositories.user_repository import UserRepository


class UserQueryService:
    """
    Serviço responsável pelas consultas de usuários.

    Esta camada concentra os casos de uso exclusivamente de leitura e utiliza
    o banco secundário regional. Como a replicação a partir do banco primário
    é assíncrona, os resultados possuem consistência eventual e podem não
    refletir imediatamente uma escrita recente.
    """

    def __init__(self, user_repository: UserRepository) -> None:
        """
        Inicializa o serviço de consultas de usuários.

        Args:
            user_repository: Repositório regional utilizado nas consultas.
        """

        self.user_repository = user_repository

    def get_by_id(self, user_id: UUID) -> User:
        """
        Retorna um usuário pelo identificador.

        Args:
            user_id: Identificador UUID do usuário.

        Returns:
            Usuário correspondente ao identificador informado.

        Raises:
            UserNotFoundError: Caso o usuário não seja encontrado.
            UserQueryError: Caso ocorra uma falha durante a consulta.
        """

        try:
            user = self.user_repository.get_by_id(user_id)
        except Exception as ex:
            raise UserQueryError('Error retrieving user.') from ex

        if user is None:
            raise UserNotFoundError('User not found.')

        return user


def get_user_query_service(
    user_repository: UserRepository = Depends(
        get_read_user_repository
    )
) -> UserQueryService:
    """
    Monta o serviço conectado ao banco regional de leitura.

    Args:
        user_repository: Repositório conectado ao banco regional de leitura.

    Returns:
        Instância de `UserQueryService` para consultas de usuários.
    """

    return UserQueryService(
        user_repository=user_repository
    )
