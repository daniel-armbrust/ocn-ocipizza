#
# services/order_query_service.py
#

from uuid import UUID

from fastapi import Depends

from app.dependencies.database import get_read_order_repository

from app.exceptions.order_exceptions import (
    OrderNotFoundError,
    OrderQueryError
)

from app.models.order import Order, OrderStatus, PaymentStatus
from app.repositories.order_repository import OrderRepository
from app.utils.utils import now_utc


class OrderQueryService:
    """
    Serviço responsável pelas consultas de pedidos.

    As consultas utilizam a réplica Global Active do OCI NoSQL na região em
    que o serviço está executando. Como a replicação entre regiões é
    assíncrona, os resultados possuem consistência eventual e podem não
    refletir imediatamente uma alteração realizada em outra região.
    """

    def __init__(self, order_repository: OrderRepository) -> None:
        """
        Inicializa o serviço de consultas de pedidos.

        Args:
            order_repository: Repositório conectado à réplica NoSQL da
                região atual.
        """

        self.order_repository = order_repository

    def get_by_user_id(self,
                       user_id: UUID,
                       limit: int = 10,
                       offset: int = 0) -> list[Order]:
        """
        Retorna uma página dos pedidos pertencentes ao usuário.

        Args:
            user_id: Identificador do usuário autenticado.
            limit: Quantidade máxima de pedidos retornados.
            offset: Quantidade de pedidos ignorados antes do retorno.

        Returns:
            Pedidos encontrados, do mais recente para o mais antigo.

        Raises:
            OrderQueryError: Quando o repositório não concluir a consulta.
        """

        try:
            return self.order_repository.get_by_user_id(
                user_id=user_id,
                limit=limit,
                offset=offset
            )
        except Exception as ex:
            raise OrderQueryError('Error retrieving orders.') from ex

    def get_by_id(self, user_id: UUID, order_id: UUID) -> Order:
        """
        Retorna um pedido pertencente ao usuário autenticado.

        A ausência do pedido e a tentativa de consultar um pedido de outro
        usuário produzem a mesma resposta para não revelar sua existência.

        Args:
            user_id: Identificador do usuário autenticado.
            order_id: Identificador do pedido solicitado.

        Returns:
            Pedido encontrado e pertencente ao usuário.

        Raises:
            OrderNotFoundError: Quando o pedido não existir ou pertencer a
                outro usuário.
            OrderQueryError: Quando o repositório não concluir a consulta.
        """

        try:
            order = self.order_repository.get_by_id(
                order_id=order_id,
                user_id=user_id
            )
        except Exception as ex:
            raise OrderQueryError('Error retrieving order.') from ex

        if order is None or order.user_id != user_id:
            raise OrderNotFoundError('Order not found.')

        return order

    def get_all(self,
                order_status: OrderStatus | None = None,
                payment_status: PaymentStatus | None = None,
                limit: int = 10,
                offset: int = 0) -> list[Order]:
        """
        Retorna uma página de pedidos para acompanhamento administrativo.

        Args:
            order_status: Estado do pedido utilizado como filtro opcional.
            payment_status: Estado do pagamento utilizado como filtro.
            limit: Quantidade máxima de pedidos retornados.
            offset: Quantidade de pedidos ignorados antes do retorno.

        Returns:
            Pedidos correspondentes aos filtros informados.

        Raises:
            OrderQueryError: Quando o repositório não concluir a consulta.
        """

        try:
            return self.order_repository.get_all(
                order_status=order_status,
                payment_status=payment_status,
                limit=limit,
                offset=offset
            )
        except Exception as ex:
            raise OrderQueryError('Error retrieving orders.') from ex

    def get_by_id_for_admin(self, order_id: UUID) -> Order:
        """
        Retorna um pedido para acompanhamento administrativo.

        Args:
            order_id: Identificador do pedido solicitado.

        Returns:
            Pedido encontrado.

        Raises:
            OrderNotFoundError: Quando o pedido não existir.
            OrderQueryError: Quando o repositório não concluir a consulta.
        """

        try:
            order = self.order_repository.get_by_id(order_id=order_id)
        except Exception as ex:
            raise OrderQueryError('Error retrieving order.') from ex

        if order is None:
            raise OrderNotFoundError('Order not found.')

        return order

    def get_summary(self) -> dict[str, int]:
        """
        Retorna os indicadores de pedidos do painel administrativo.

        Returns:
            Quantidades de pedidos de hoje e dos estados operacionais.

        Raises:
            OrderQueryError: Quando o repositório não concluir as consultas
                agregadas.
        """

        today_start = now_utc().replace(
            hour=0,
            minute=0,
            second=0,
            microsecond=0
        )

        try:
            return self.order_repository.get_summary(
                created_since=today_start
            )
        except Exception as ex:
            raise OrderQueryError(
                'Error retrieving order summary.',
            ) from ex


def get_order_query_service(
    order_repository: OrderRepository = Depends(
        get_read_order_repository
    ),
) -> OrderQueryService:
    """
    Monta o serviço conectado à réplica NoSQL da região atual.

    Args:
        order_repository: Repositório regional de pedidos.

    Returns:
        Serviço configurado para as consultas de pedidos.
    """

    return OrderQueryService(
        order_repository=order_repository
    )
