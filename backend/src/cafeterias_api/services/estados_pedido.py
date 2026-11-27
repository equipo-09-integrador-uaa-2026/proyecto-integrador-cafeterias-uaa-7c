
"""Servicio para transiciones administrativas de pedidos."""

from uuid import UUID

from cafeterias_api.domain.pedidos import EstadoPedidoActualizado
from cafeterias_api.repositories.estados_pedido import (
    RepositorioEstadosPedido,
)


class ServicioEstadosPedido:
    def __init__(
        self,
        repositorio: RepositorioEstadosPedido,
    ) -> None:
        self._repositorio = repositorio

    def cambiar_estado(
        self,
        *,
        id_usuario: UUID,
        id_pedido: UUID,
        nuevo_estado: str,
    ) -> EstadoPedidoActualizado:
        return self._repositorio.cambiar_estado(
            id_usuario=id_usuario,
            id_pedido=id_pedido,
            nuevo_estado=nuevo_estado,
        )
