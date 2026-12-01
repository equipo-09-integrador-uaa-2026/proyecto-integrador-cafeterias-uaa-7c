
"""Servicio de administracion de responsables - Issue #124."""

from typing import Protocol
from uuid import UUID


class RepositorioResponsables(Protocol):
    """Contrato para persistir responsables."""

    def buscar_usuario(
        self,
        *,
        id_actor: UUID,
        correo: str,
    ) -> dict | None: ...

    def listar_responsables(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
    ) -> list[dict]: ...

    def asignar_responsable(
        self,
        *,
        id_actor: UUID,
        id_usuario: UUID,
        id_establecimiento: UUID,
    ) -> dict: ...

    def revocar_responsable(
        self,
        *,
        id_actor: UUID,
        id_usuario: UUID,
        id_establecimiento: UUID,
    ) -> None: ...


class ServicioResponsables:
    """Coordinar operaciones administrativas autorizadas."""

    def __init__(
        self,
        repositorio: RepositorioResponsables,
    ) -> None:
        self._repositorio = repositorio

    def buscar_usuario(
        self,
        *,
        id_actor: UUID,
        correo: str,
    ) -> dict | None:
        return self._repositorio.buscar_usuario(
            id_actor=id_actor,
            correo=correo.strip().lower(),
        )

    def listar_responsables(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
    ) -> list[dict]:
        return self._repositorio.listar_responsables(
            id_actor=id_actor,
            id_establecimiento=id_establecimiento,
        )

    def asignar_responsable(
        self,
        *,
        id_actor: UUID,
        id_usuario: UUID,
        id_establecimiento: UUID,
    ) -> dict:
        return self._repositorio.asignar_responsable(
            id_actor=id_actor,
            id_usuario=id_usuario,
            id_establecimiento=id_establecimiento,
        )

    def revocar_responsable(
        self,
        *,
        id_actor: UUID,
        id_usuario: UUID,
        id_establecimiento: UUID,
    ) -> None:
        self._repositorio.revocar_responsable(
            id_actor=id_actor,
            id_usuario=id_usuario,
            id_establecimiento=id_establecimiento,
        )
