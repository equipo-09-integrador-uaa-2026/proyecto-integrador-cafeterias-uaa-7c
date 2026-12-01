
"""Contratos JSON para el registro de consumidores."""

import re
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator


class RegistroUsuarioSolicitud(BaseModel):
    """Datos que puede proporcionar un consumidor."""

    model_config = ConfigDict(extra="forbid")

    nombre: str = Field(
        strict=True,
        min_length=1,
        max_length=150,
    )

    correo: str = Field(
        strict=True,
        min_length=3,
        max_length=255,
    )

    contrasena: str = Field(
        strict=True,
        min_length=12,
        max_length=128,
        repr=False,
    )

    id_campus_origen: int | None = Field(
        default=None,
        strict=True,
        ge=1,
        le=32767,
    )

    @field_validator("nombre")
    @classmethod
    def validar_nombre(cls, valor: str) -> str:
        nombre = " ".join(valor.split())

        if not nombre:
            raise ValueError("El nombre es obligatorio")

        if len(nombre) > 150:
            raise ValueError("El nombre es demasiado largo")

        return nombre

    @field_validator("correo")
    @classmethod
    def validar_correo(cls, valor: str) -> str:
        correo = valor.strip().lower()

        if not re.fullmatch(
            r"[^@\s]+@[^@\s]+\.[^@\s]+",
            correo,
        ):
            raise ValueError("El correo no tiene un formato valido")

        return correo

    @field_validator("contrasena")
    @classmethod
    def validar_contrasena(cls, valor: str) -> str:
        if "\x00" in valor:
            raise ValueError("La contrasena contiene caracteres invalidos")

        return valor



class RegistroUsuarioRespuesta(BaseModel):
    """Datos publicos devueltos despues del registro."""

    id_usuario: UUID
    nombre: str
    correo: str
