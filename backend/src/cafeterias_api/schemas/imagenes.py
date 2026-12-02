
"""Respuesta de la carga de imagenes de productos."""

from pydantic import BaseModel, Field


class ImagenProductoRespuesta(BaseModel):
    """URL publica relativa de la imagen almacenada."""

    imagen_url: str = Field(
        min_length=1,
        max_length=2048,
    )
