
"""Esquemas de entrada para administrar productos y menus."""

from decimal import Decimal
from typing import Self
from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    StrictBool,
    field_validator,
    model_validator,
)

PRECIO_MAXIMO_CENTAVOS = 9_999_999_999


class DatosProductoSolicitud(BaseModel):
    """Campos generales reutilizados al crear y editar productos."""

    model_config = ConfigDict(extra="forbid")

    id_categoria: UUID
    nombre: str = Field(min_length=1, max_length=150)
    descripcion: str = Field(default="", max_length=2000)
    ingredientes: list[str] = Field(default_factory=list, max_length=30)
    alergenos: str = Field(default="", max_length=500)
    imagen_url: str | None = Field(default=None, max_length=2048)

    @field_validator("nombre")
    @classmethod
    def validar_nombre(cls, valor: str) -> str:
        nombre = valor.strip()
        if not nombre:
            raise ValueError("El nombre no puede estar vacio")
        return nombre

    @field_validator("ingredientes")
    @classmethod
    def validar_ingredientes(cls, valores: list[str]) -> list[str]:
        ingredientes = []

        for valor in valores:
            ingrediente = valor.strip()

            if not ingrediente:
                raise ValueError("Los ingredientes no pueden estar vacios")

            if "," in ingrediente:
                raise ValueError(
                    "Cada ingrediente debe enviarse por separado"
                )

            if len(ingrediente) > 100:
                raise ValueError("Ingrediente demasiado largo")

            ingredientes.append(ingrediente)

        return ingredientes


class ProductoCrearSolicitud(DatosProductoSolicitud):
    """Datos para registrar un producto en un establecimiento."""

    id_establecimiento: UUID
    precio_centavos: int = Field(
        strict=True,
        ge=0,
        le=PRECIO_MAXIMO_CENTAVOS,
    )
    disponible: StrictBool = True

    def precio_en_pesos(self) -> Decimal:
        return Decimal(self.precio_centavos) / Decimal(100)


class ProductoEditarSolicitud(DatosProductoSolicitud):
    """Reemplazo completo de los datos generales del producto."""


class MenuActualizarSolicitud(BaseModel):
    """Cambios permitidos sobre precio y disponibilidad."""

    model_config = ConfigDict(extra="forbid")

    precio_centavos: int | None = Field(
        default=None,
        strict=True,
        ge=0,
        le=PRECIO_MAXIMO_CENTAVOS,
    )
    disponible: StrictBool | None = None

    @model_validator(mode="after")
    def validar_cambios(self) -> Self:
        if self.precio_centavos is None and self.disponible is None:
            raise ValueError(
                "Debe proporcionar precio_centavos o disponible"
            )
        return self


class ProductoCreadoRespuesta(BaseModel):
    """Identificador del producto registrado correctamente."""

    id_producto: UUID