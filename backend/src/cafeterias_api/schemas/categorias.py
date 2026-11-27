
"""Respuesta HTTP de categorias."""

from uuid import UUID

from pydantic import BaseModel, ConfigDict


class CategoriaRespuesta(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id_categoria: UUID
    nombre: str
