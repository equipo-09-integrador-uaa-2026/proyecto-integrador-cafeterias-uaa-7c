
"""Contratos de lectura de foros."""

from datetime import datetime
from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    field_validator,
)


class ForoRespuesta(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id_foro: UUID
    id_establecimiento: UUID | None
    nombre_establecimiento: str | None
    id_campus: int | None


class PreguntaRespuesta(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id_pregunta: UUID
    id_foro: UUID
    id_usuario: UUID
    autor: str
    id_campus: int | None
    contenido: str
    fecha_creacion: datetime


class RespuestaForoRespuesta(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id_respuesta: UUID
    id_pregunta: UUID
    id_usuario: UUID
    autor: str
    contenido: str
    fecha_creacion: datetime


class ContenidoForoSolicitud(BaseModel):
    model_config = ConfigDict(extra="forbid")

    contenido: str = Field(
        strict=True,
        min_length=1,
        max_length=2000,
    )

    @field_validator("contenido")
    @classmethod
    def normalizar_contenido(cls, valor: str) -> str:
        if "\x00" in valor:
            raise ValueError(
                "El texto contiene un caracter no permitido"
            )

        contenido = valor.strip()

        if not contenido:
            raise ValueError(
                "El contenido no puede estar vacio"
            )

        return contenido


class PreguntaCrearSolicitud(ContenidoForoSolicitud):
    id_campus: int | None = Field(
        default=None,
        strict=True,
        ge=1,
        le=32767,
    )


class RespuestaCrearSolicitud(ContenidoForoSolicitud):
    pass
