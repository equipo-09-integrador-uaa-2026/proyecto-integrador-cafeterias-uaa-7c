
"""Publicaciones transaccionales de preguntas y respuestas."""

from typing import Protocol
from uuid import UUID

import psycopg
from psycopg import IsolationLevel
from psycopg.rows import dict_row

from cafeterias_api.domain.excepciones import (
    ClasificacionCampusInvalida,
    ForoNoEncontrado,
    PermisoDenegado,
    PreguntaNoEncontrada,
    UsuarioForoNoEncontrado,
)
from cafeterias_api.domain.foros import PreguntaForo, RespuestaForo
from cafeterias_api.repositories.permisos import (
    CONSULTA_PERMISO_ADMINISTRAR,
)


class RepositorioPublicacionesForo(Protocol):
    def crear_pregunta(
        self,
        *,
        id_usuario: UUID,
        id_foro: UUID,
        contenido: str,
        id_campus: int | None,
    ) -> PreguntaForo: ...

    def crear_respuesta(
        self,
        *,
        id_usuario: UUID,
        id_pregunta: UUID,
        contenido: str,
    ) -> RespuestaForo: ...


class RepositorioPublicacionesForoPostgres:
    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def _conectar(self) -> psycopg.Connection:
        conexion = psycopg.connect(
            self._dsn,
            row_factory=dict_row,
        )

        try:
            conexion.isolation_level = IsolationLevel.SERIALIZABLE
        except Exception:
            conexion.close()
            raise

        return conexion

    @staticmethod
    def _obtener_autor(cursor, id_usuario: UUID) -> str:
        cursor.execute(
            """
            SELECT nombre
            FROM public.usuario
            WHERE id_usuario = %s
            """,
            (id_usuario,),
        )

        usuario = cursor.fetchone()

        if usuario is None:
            raise UsuarioForoNoEncontrado(
                "El usuario autenticado ya no existe"
            )

        return usuario["nombre"]

    def crear_pregunta(
        self,
        *,
        id_usuario: UUID,
        id_foro: UUID,
        contenido: str,
        id_campus: int | None,
    ) -> PreguntaForo:
        with (
            self._conectar() as conexion,
            conexion.cursor() as cursor,
        ):
            autor = self._obtener_autor(
                cursor,
                id_usuario,
            )

            cursor.execute(
                """
                SELECT f.id_establecimiento
                FROM public.foro AS f
                LEFT JOIN public.establecimiento AS e
                  ON e.id_establecimiento =
                     f.id_establecimiento
                WHERE f.id_foro = %s
                  AND (
                      f.id_establecimiento IS NULL
                      OR e.activo = TRUE
                  )
                """,
                (id_foro,),
            )

            foro = cursor.fetchone()

            if foro is None:
                raise ForoNoEncontrado(
                    "Foro no encontrado"
                )

            if (
                foro["id_establecimiento"] is not None
                and id_campus is not None
            ):
                raise ClasificacionCampusInvalida(
                    "Solo el foro general admite campus"
                )

            cursor.execute(
                """
                INSERT INTO public.pregunta (
                    id_foro,
                    id_usuario,
                    id_campus,
                    contenido
                )
                VALUES (%s, %s, %s, %s)
                RETURNING
                    id_pregunta,
                    id_foro,
                    id_usuario,
                    id_campus,
                    contenido,
                    fecha_creacion
                """,
                (
                    id_foro,
                    id_usuario,
                    id_campus,
                    contenido,
                ),
            )

            fila = cursor.fetchone()

            if fila is None:
                raise RuntimeError(
                    "No se pudo recuperar la pregunta creada"
                )

            resultado = PreguntaForo(
                id_pregunta=fila["id_pregunta"],
                id_foro=fila["id_foro"],
                id_usuario=fila["id_usuario"],
                autor=autor,
                id_campus=fila["id_campus"],
                contenido=fila["contenido"],
                fecha_creacion=fila["fecha_creacion"],
            )

        return resultado

    def crear_respuesta(
        self,
        *,
        id_usuario: UUID,
        id_pregunta: UUID,
        contenido: str,
    ) -> RespuestaForo:
        with (
            self._conectar() as conexion,
            conexion.cursor() as cursor,
        ):
            autor = self._obtener_autor(
                cursor,
                id_usuario,
            )

            cursor.execute(
                """
                SELECT f.id_establecimiento
                FROM public.pregunta AS p
                JOIN public.foro AS f
                  ON f.id_foro = p.id_foro
                LEFT JOIN public.establecimiento AS e
                  ON e.id_establecimiento =
                     f.id_establecimiento
                WHERE p.id_pregunta = %s
                  AND (
                      f.id_establecimiento IS NULL
                      OR e.activo = TRUE
                  )
                """,
                (id_pregunta,),
            )

            foro = cursor.fetchone()

            if foro is None:
                raise PreguntaNoEncontrada(
                    "Pregunta no encontrada"
                )

            if foro["id_establecimiento"] is None:
                # Foro general: solamente ADMIN_GENERAL.
                cursor.execute(
                    """
                    SELECT EXISTS (
                        SELECT 1
                        FROM public.usuario_rol
                        WHERE id_usuario = %s
                          AND id_rol = 3
                    ) AS permitido
                    """,
                    (id_usuario,),
                )

            else:
                # Foro particular: ADMIN_GENERAL o gestor
                # asignado a ese establecimiento activo.
                cursor.execute(
                    CONSULTA_PERMISO_ADMINISTRAR,
                    (
                        foro["id_establecimiento"],
                        id_usuario,
                    ),
                )

            permiso = cursor.fetchone()

            if not permiso or not permiso["permitido"]:
                raise PermisoDenegado(
                    "No tiene permiso para responder"
                )

            cursor.execute(
                """
                INSERT INTO public.respuesta (
                    id_pregunta,
                    id_usuario,
                    contenido
                )
                VALUES (%s, %s, %s)
                RETURNING
                    id_respuesta,
                    id_pregunta,
                    id_usuario,
                    contenido,
                    fecha_creacion
                """,
                (
                    id_pregunta,
                    id_usuario,
                    contenido,
                ),
            )

            fila = cursor.fetchone()

            if fila is None:
                raise RuntimeError(
                    "No se pudo recuperar la respuesta creada"
                )

            resultado = RespuestaForo(
                id_respuesta=fila["id_respuesta"],
                id_pregunta=fila["id_pregunta"],
                id_usuario=fila["id_usuario"],
                autor=autor,
                contenido=fila["contenido"],
                fecha_creacion=fila["fecha_creacion"],
            )

        return resultado
