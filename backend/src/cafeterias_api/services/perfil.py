
"""Servicio para obtener el perfil de la cuenta."""

from uuid import UUID

from cafeterias_api.domain.perfil import PerfilUsuario
from cafeterias_api.repositories.perfil import RepositorioPerfil


class ServicioPerfil:
    def __init__(
        self,
        repositorio: RepositorioPerfil,
    ) -> None:
        self._repositorio = repositorio

    def obtener(
        self,
        id_usuario: UUID,
    ) -> PerfilUsuario | None:
        return self._repositorio.obtener(id_usuario)
