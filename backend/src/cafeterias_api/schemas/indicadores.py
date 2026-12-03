"""Contratos de datos para los indicadores de un establecimiento."""

from datetime import date
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class PeriodoIndicadores(BaseModel):
    model_config = ConfigDict(extra="forbid")

    desde: date
    hasta: date
    zona_horaria: str


class PedidosDia(BaseModel):
    model_config = ConfigDict(extra="forbid")

    fecha: date
    cantidad: int = Field(ge=0)


class ProductoMasVendido(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id_producto: UUID
    nombre: str
    unidades_vendidas: int = Field(ge=0)


class IndicadoresRespuesta(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id_establecimiento: UUID
    periodo: PeriodoIndicadores
    pedidos_por_dia: list[PedidosDia]
    productos_mas_vendidos: list[ProductoMasVendido]
