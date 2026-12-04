"""Formato de pedidos del gestor para Flutter."""

from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class ProductoPedidoGestorRespuesta(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id_producto: UUID
    nombre: str
    cantidad: int = Field(ge=1)


class PedidoGestorRespuesta(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id_pedido: UUID
    fecha_hora: datetime
    estado: str
    total_centavos: int = Field(ge=0)
    productos: list[ProductoPedidoGestorRespuesta]
    transiciones_permitidas: list[str]
