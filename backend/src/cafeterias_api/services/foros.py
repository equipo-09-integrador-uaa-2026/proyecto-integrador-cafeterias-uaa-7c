
"""Servicio de consulta de foros."""

from uuid import UUID

from cafeterias_api.domain.foros import (
    ForoResumen,
    PreguntaForo,
    RespuestaForo,
)
from cafeterias_api.repositories.foros import (
    RepositorioForos,
)


class ServicioForos:
    def __init__(
        self,
        repositorio: RepositorioForos,
    ) -> None:
        self._repositorio = repositorio

    def listar_foros(self) -> list[ForoResumen]:
        return self._repositorio.listar_foros()

    def listar_preguntas(
        self,
        id_foro: UUID,
        id_campus: int | None = None,
    ) -> list[PreguntaForo]:
        return self._repositorio.listar_preguntas(
            id_foro,
            id_campus,
        )

    def listar_respuestas(
        self,
        id_pregunta: UUID,
    ) -> list[RespuestaForo]:
        return self._repositorio.listar_respuestas(
            id_pregunta,
        )
