#
# services/user_admin_query_service.py
#

from uuid import UUID

from fastapi import Depends

from app.dependencies.database import get_read_user_repository

from app.exceptions.user_exceptions import (
    UserNotFoundError,
    UserQueryError
)

from app.models.user import User
from app.repositories.user_repository import UserRepository


class UserAdminQueryService:
    """
    Serviço responsável pelas consultas administrativas de usuários.

    Esta camada concentra os casos de uso administrativos exclusivamente de
    leitura e utiliza o banco secundário regional. Como a replicação a partir
    do banco primário é assíncrona, os resultados possuem consistência
    eventual e podem não refletir imediatamente uma alteração administrativa.
    """

    def __init__(self, user_repository: UserRepository) -> None:
        """
        Inicializa o serviço de consultas administrativas.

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
            Usuário encontrado.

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

    def get_all(
            self,
            email: str | None = None,
            confirmed: bool | None = None,
            is_admin: bool | None = None,
            is_kitchen: bool | None = None,
            limit: int = 50,
            offset: int = 0
        ) -> list[User]:
        """
        Retorna os usuários de acordo com os filtros administrativos.

        Args:
            email: Parte do endereço de e-mail utilizada como filtro.
            confirmed: Filtra pelo estado de confirmação.
            is_admin: Filtra pelo privilégio administrativo.
            is_kitchen: Filtra pelo acesso às funcionalidades da cozinha.
            limit: Quantidade máxima de usuários retornados.
            offset: Quantidade de registros ignorados.

        Returns:
            Lista de usuários encontrados.

        Raises:
            UserQueryError: Caso ocorra uma falha durante a consulta.
        """

        try:
            return self.user_repository.get_all(
                email=email,
                confirmed=confirmed,
                is_admin=is_admin,
                is_kitchen=is_kitchen,
                limit=limit,
                offset=offset
            )
        except Exception as ex:
            raise UserQueryError('Error retrieving users.') from ex


def get_user_admin_query_service(
    user_repository: UserRepository = Depends(
        get_read_user_repository
    )
) -> UserAdminQueryService:
    """
    Monta o serviço administrativo conectado ao banco regional de leitura.

    Args:
        user_repository: Repositório conectado ao banco regional de leitura.

    Returns:
        Instância de `UserAdminQueryService` para consultas administrativas.
    """

    return UserAdminQueryService(
        user_repository=user_repository
    )
