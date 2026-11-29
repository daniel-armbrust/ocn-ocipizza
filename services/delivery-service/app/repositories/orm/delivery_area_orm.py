#
# repositories/orm/delivery_area_orm.py
#

from app.repositories.orm.base import Base


class DeliveryAreaORM(Base):
    """Modelo reservado para a futura persistência relacional."""

    __abstract__ = True
