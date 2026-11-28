
"""Modelos de dominio para los foros."""

from dataclasses import dataclass
from datetime import datetime
from uuid import UUID


@dataclass(frozen=True, slots=True)
class ForoResumen:
    id_foro: UUID
    id_establecimiento: UUID | None
    nombre_establecimiento: str | None
    id_campus: int | None


@dataclass(frozen=True, slots=True)
class PreguntaForo:
    id_pregunta: UUID
    id_foro: UUID
    id_usuario: UUID
    autor: str
    id_campus: int | None
    contenido: str
    fecha_creacion: datetime


@dataclass(frozen=True, slots=True)
class RespuestaForo:
    id_respuesta: UUID
    id_pregunta: UUID
    id_usuario: UUID
    autor: str
    contenido: str
    fecha_creacion: datetime
