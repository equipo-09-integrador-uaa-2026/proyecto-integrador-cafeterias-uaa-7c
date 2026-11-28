
"""Perfil del usuario autenticado."""

from dataclasses import dataclass
from uuid import UUID


@dataclass(frozen=True, slots=True)
class PerfilUsuario:
    id_usuario: UUID
    nombre: str
    roles: tuple[str, ...]
    establecimientos: tuple[UUID, ...]
