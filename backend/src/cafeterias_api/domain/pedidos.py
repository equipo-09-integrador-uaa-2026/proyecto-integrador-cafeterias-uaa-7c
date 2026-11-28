
"""Modelos de dominio para pedidos."""

from dataclasses import dataclass
from datetime import datetime
from decimal import Decimal
from uuid import UUID


@dataclass(frozen=True, slots=True)
class LineaPedido:
    id_producto: UUID
    cantidad: int
    comentario: str | None = None

@dataclass(frozen=True, slots=True)
class PedidoRegistrado:
    id_pedido: UUID
    estado: str
    total: Decimal


@dataclass(frozen=True, slots=True)
class ResumenPedido:
    id_pedido: UUID
    id_establecimiento: UUID
    id_campus: int
    fecha_hora: datetime
    estado: str
    total: Decimal
    metodo_pago: str


@dataclass(frozen=True, slots=True)
class DetalleProductoPedido:
    id_producto: UUID
    cantidad: int
    precio_unitario: Decimal
    comentario: str | None = None


@dataclass(frozen=True, slots=True)
class MovimientoEstadoPedido:
    estado: str
    fecha_hora: datetime


@dataclass(frozen=True, slots=True)
class PedidoCompleto:
    resumen: ResumenPedido
    productos: tuple[DetalleProductoPedido, ...]
    historial: tuple[MovimientoEstadoPedido, ...]


@dataclass(frozen=True, slots=True)
class EstadoPedidoActualizado:
    id_pedido: UUID
    estado: str

TRANSICIONES_PEDIDO: dict[str, frozenset[str]] = {
    "PENDIENTE": frozenset({
        "ACEPTADO",
        "CANCELADO",
    }),
    "ACEPTADO": frozenset({
        "EN_PREPARACION",
        "CANCELADO",
    }),
    "EN_PREPARACION": frozenset({
        "LISTO_PARA_RECOGER",
        "CANCELADO",
    }),
    "LISTO_PARA_RECOGER": frozenset({
        "ENTREGADO",
        "NO_RECOGIDO",
    }),
    "ENTREGADO": frozenset(),
    "CANCELADO": frozenset(),
    "NO_RECOGIDO": frozenset(),
}
