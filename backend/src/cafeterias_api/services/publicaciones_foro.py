
"""Servicio de publicación de preguntas y respuestas."""

from uuid import UUID

from cafeterias_api.domain.foros import PreguntaForo, RespuestaForo
from cafeterias_api.repositories.publicaciones_foro import (
    RepositorioPublicacionesForo,
)


class ServicioPublicacionesForo:
    def __init__(
        self,
        repositorio: RepositorioPublicacionesForo,
    ) -> None:
        self._repositorio = repositorio

    def crear_pregunta(
        self,
        *,
        id_usuario: UUID,
        id_foro: UUID,
        contenido: str,
        id_campus: int | None,
    ) -> PreguntaForo:
        return self._repositorio.crear_pregunta(
            id_usuario=id_usuario,
            id_foro=id_foro,
            contenido=contenido,
            id_campus=id_campus,
        )

    def crear_respuesta(
        self,
        *,
        id_usuario: UUID,
        id_pregunta: UUID,
        contenido: str,
    ) -> RespuestaForo:
        return self._repositorio.crear_respuesta(
            id_usuario=id_usuario,
            id_pregunta=id_pregunta,
            contenido=contenido,
        )
