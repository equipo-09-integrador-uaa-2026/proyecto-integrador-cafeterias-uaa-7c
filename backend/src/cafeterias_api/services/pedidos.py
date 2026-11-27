
"""Servicio de registro de pedidos."""

from uuid import UUID

from cafeterias_api.domain.pedidos import (
    LineaPedido,
    PedidoCompleto,
    PedidoRegistrado,
    ResumenPedido,
)
from cafeterias_api.repositories.pedidos import RepositorioPedidos


class ServicioPedidos:
    def __init__(self, repositorio: RepositorioPedidos) -> None:
        self._repositorio = repositorio

    def registrar(
        self,
        *,
        id_usuario: UUID,
        id_establecimiento: UUID,
        productos: tuple[LineaPedido, ...],
        metodo_pago: str,
    ) -> PedidoRegistrado:
        return self._repositorio.registrar(
            id_usuario=id_usuario,
            id_establecimiento=id_establecimiento,
            productos=productos,
            metodo_pago=metodo_pago,
        )

    def listar_propios(
        self,
        id_usuario: UUID,
    ) -> list[ResumenPedido]:
        return self._repositorio.listar_propios(id_usuario)

    def obtener_propio(
        self,
        id_usuario: UUID,
        id_pedido: UUID,
    ) -> PedidoCompleto:
        return self._repositorio.obtener_propio(
            id_usuario,
            id_pedido,
        )
