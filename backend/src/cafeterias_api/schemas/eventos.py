
"""Contrato validado de eventos analiticos para MongoDB."""

from datetime import datetime
from typing import Literal

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    field_validator,
)

from cafeterias_api.etl.generador_sintetico import TIPOS_EVENTO


class EventoConsultaDocumento(BaseModel):
    """Documento permitido para eventos de consulta."""

    model_config = ConfigDict(extra="forbid")

    id_evento: int = Field(strict=True, gt=0)
    fecha_hora_utc: datetime
    id_campus: int = Field(strict=True, gt=0)
    id_establecimiento: int = Field(strict=True, gt=0)
    id_producto: int = Field(strict=True, gt=0)
    tipo_evento: str
    duracion_ms: int = Field(strict=True, ge=0)
    resultado: Literal["ok", "error"]

    @field_validator("fecha_hora_utc")
    @classmethod
    def validar_fecha(cls, valor: datetime) -> datetime:
        if valor.tzinfo is None or valor.utcoffset() is None:
            raise ValueError("La fecha debe tener zona horaria")
        return valor

    @field_validator("tipo_evento")
    @classmethod
    def validar_tipo_evento(cls, valor: str) -> str:
        if valor not in TIPOS_EVENTO:
            raise ValueError("Tipo de evento no permitido")
        return valor
