
"""Contratos JSON para registrar pedidos."""

from datetime import datetime
from typing import Literal, Self
from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    field_validator,
    model_validator,
)


class ProductoPedidoSolicitud(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id_producto: UUID
    cantidad: int = Field(strict=True, ge=1, le=20)
    comentario: str | None = Field(
        default=None,
        max_length=500,
    )

    @field_validator("comentario")
    @classmethod
    def normalizar_comentario(
        cls,
        valor: str | None,
    ) -> str | None:
        if valor is None:
            return None

        if "\x00" in valor:
            raise ValueError(
                "El comentario contiene un caracter no permitido"
            )

        comentario = valor.strip()
        return comentario or None


class PedidoCrearSolicitud(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id_establecimiento: UUID
    productos: list[ProductoPedidoSolicitud] = Field(
        min_length=1,
        max_length=30,
    )
    metodo_pago: Literal[
        "EFECTIVO",
        "TARJETA_SIMULADA",
    ] = "EFECTIVO"

    @model_validator(mode="after")
    def validar_productos_unicos(self) -> Self:
        identificadores = [
            producto.id_producto
            for producto in self.productos
        ]

        if len(identificadores) != len(set(identificadores)):
            raise ValueError(
                "No se permite repetir un producto en el carrito"
            )

        return self

class PedidoCreadoRespuesta(BaseModel):
    id_pedido: UUID
    estado: str
    total_centavos: int = Field(ge=0)


class PedidoResumenRespuesta(BaseModel):
    id_pedido: UUID
    id_establecimiento: UUID
    id_campus: int
    fecha_hora: datetime
    estado: str
    total_centavos: int
    metodo_pago: str


class DetalleProductoRespuesta(BaseModel):
    id_producto: UUID
    cantidad: int
    precio_unitario_centavos: int
    subtotal_centavos: int
    comentario: str | None = None


class MovimientoEstadoRespuesta(BaseModel):
    estado: str
    fecha_hora: datetime


class PedidoCompletoRespuesta(BaseModel):
    pedido: PedidoResumenRespuesta
    productos: list[DetalleProductoRespuesta]
    historial: list[MovimientoEstadoRespuesta]

class EstadoPedidoSolicitud(BaseModel):
    model_config = ConfigDict(extra="forbid")

    estado: Literal[
        "ACEPTADO",
        "EN_PREPARACION",
        "LISTO_PARA_RECOGER",
        "ENTREGADO",
        "CANCELADO",
        "NO_RECOGIDO",
    ]


class EstadoPedidoRespuesta(BaseModel):
    id_pedido: UUID
    estado: str
