"""Servicio de listado de pedidos con estados siguientes para Flutter."""

from decimal import Decimal
from typing import Protocol
from uuid import UUID

from cafeterias_api.domain.pedidos import TRANSICIONES_PEDIDO

# Orden visual estable, sin inventar transiciones nuevas.
ORDEN_ESTADOS = (
    "ACEPTADO",
    "EN_PREPARACION",
    "LISTO_PARA_RECOGER",
    "ENTREGADO",
    "NO_RECOGIDO",
    "CANCELADO",
)


class RepositorioPedidosGestor(Protocol):
    def listar(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
        limite: int,
        desplazamiento: int,
    ) -> tuple[list[dict], list[dict]]: ...


class ServicioPedidosGestor:
    def __init__(self, repositorio: RepositorioPedidosGestor) -> None:
        self._repositorio = repositorio

    def listar(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
        limite: int,
        desplazamiento: int,
    ) -> list[dict]:
        pedidos, productos = self._repositorio.listar(
            id_actor=id_actor,
            id_establecimiento=id_establecimiento,
            limite=limite,
            desplazamiento=desplazamiento,
        )
        productos_por_pedido: dict[UUID, list[dict]] = {
            pedido["id_pedido"]: [] for pedido in pedidos
        }
        for producto in productos:
            id_pedido = producto["id_pedido"]
            if id_pedido in productos_por_pedido:
                productos_por_pedido[id_pedido].append(
                    {
                        "id_producto": producto["id_producto"],
                        "nombre": producto["nombre"],
                        "cantidad": producto["cantidad"],
                        "comentario": producto["comentario"],
                    }
                )

        respuesta = []
        for pedido in pedidos:
            estado = pedido["estado"]
            permitidos = TRANSICIONES_PEDIDO.get(estado, frozenset())
            respuesta.append(
                {
                    "id_pedido": pedido["id_pedido"],
                    "nombre_cliente": pedido["nombre_cliente"],
                    "fecha_hora": pedido["fecha_hora"],
                    "estado": estado,
                    "total_centavos": int(Decimal(pedido["total"]) * 100),
                    "productos": productos_por_pedido[pedido["id_pedido"]],
                    "transiciones_permitidas": [
                        siguiente
                        for siguiente in ORDEN_ESTADOS
                        if siguiente in permitidos
                    ],
                }
            )
        return respuesta
