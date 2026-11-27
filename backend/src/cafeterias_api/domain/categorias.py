
"""Entidad de categoria del catalogo."""

from dataclasses import dataclass
from uuid import UUID


@dataclass(frozen=True, slots=True)
class Categoria:
    id_categoria: UUID
    nombre: str
