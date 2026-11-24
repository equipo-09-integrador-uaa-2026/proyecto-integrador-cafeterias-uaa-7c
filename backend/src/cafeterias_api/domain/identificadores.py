"""Identificadores del API: números solo en demos antiguas, UUID en PostgreSQL."""

from typing import Annotated
from uuid import UUID

from pydantic import AfterValidator


def validar_identificador(valor: int | UUID) -> int | UUID:
    if isinstance(valor, int) and (isinstance(valor, bool) or valor <= 0):
        raise ValueError("El identificador debe ser positivo")
    return valor


IdentificadorEntidad = Annotated[int | UUID, AfterValidator(validar_identificador)]
