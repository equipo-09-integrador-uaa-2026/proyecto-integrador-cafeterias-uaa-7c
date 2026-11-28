
"""Consultas PostgreSQL para foros, preguntas y respuestas."""

from typing import Protocol
from uuid import UUID

import psycopg
from psycopg.rows import dict_row

from cafeterias_api.domain.excepciones import (
    ClasificacionCampusInvalida,
    ForoNoEncontrado,
    PreguntaNoEncontrada,
)
from cafeterias_api.domain.foros import (
    ForoResumen,
    PreguntaForo,
    RespuestaForo,
)


class RepositorioForos(Protocol):
    def listar_foros(self) -> list[ForoResumen]: ...

    def listar_preguntas(
        self,
        id_foro: UUID,
        id_campus: int | None = None,
    ) -> list[PreguntaForo]: ...

    def listar_respuestas(
        self,
        id_pregunta: UUID,
    ) -> list[RespuestaForo]: ...


class RepositorioForosPostgres:
    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    @staticmethod
    def _convertir_foro(fila: dict) -> ForoResumen:
        return ForoResumen(
            id_foro=fila["id_foro"],
            id_establecimiento=fila["id_establecimiento"],
            nombre_establecimiento=fila["nombre_establecimiento"],
            id_campus=fila["id_campus"],
        )

    def listar_foros(self) -> list[ForoResumen]:
        consulta = """
            SELECT
                f.id_foro,
                f.id_establecimiento,
                e.nombre AS nombre_establecimiento,
                c.id_campus
            FROM foro AS f
            LEFT JOIN establecimiento AS e
                ON e.id_establecimiento = f.id_establecimiento
            LEFT JOIN cafeteria AS c
                ON c.id_cafeteria = e.id_cafeteria
            WHERE f.id_establecimiento IS NULL
               OR e.activo = TRUE
            ORDER BY
                f.id_establecimiento NULLS FIRST,
                f.id_foro
        """

        with (
            psycopg.connect(
                self._dsn,
                row_factory=dict_row,
            ) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(consulta)
            filas = cursor.fetchall()

        return [
            self._convertir_foro(fila)
            for fila in filas
        ]

    def obtener_foro(
        self,
        id_foro: UUID,
    ) -> ForoResumen:
        consulta = """
            SELECT
                f.id_foro,
                f.id_establecimiento,
                e.nombre AS nombre_establecimiento,
                c.id_campus
            FROM foro AS f
            LEFT JOIN establecimiento AS e
                ON e.id_establecimiento = f.id_establecimiento
            LEFT JOIN cafeteria AS c
                ON c.id_cafeteria = e.id_cafeteria
            WHERE f.id_foro = %s
              AND (
                  f.id_establecimiento IS NULL
                  OR e.activo = TRUE
              )
        """

        with (
            psycopg.connect(
                self._dsn,
                row_factory=dict_row,
            ) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(consulta, (id_foro,))
            fila = cursor.fetchone()

        if fila is None:
            raise ForoNoEncontrado(
                "Foro no encontrado"
            )

        return self._convertir_foro(fila)

    def listar_preguntas(
        self,
        id_foro: UUID,
        id_campus: int | None = None,
    ) -> list[PreguntaForo]:
        foro = self.obtener_foro(id_foro)

        if (
            foro.id_establecimiento is not None
            and id_campus is not None
        ):
            raise ClasificacionCampusInvalida(
                "Solo el foro general admite filtro por campus"
            )

        consulta = """
            SELECT
                p.id_pregunta,
                p.id_foro,
                p.id_usuario,
                u.nombre AS autor,
                p.id_campus,
                p.contenido,
                p.fecha_creacion
            FROM pregunta AS p
            JOIN usuario AS u
                ON u.id_usuario = p.id_usuario
            WHERE p.id_foro = %s
              AND (
                  %s::SMALLINT IS NULL
                  OR p.id_campus = %s
              )
            ORDER BY
                p.fecha_creacion DESC,
                p.id_pregunta DESC
            LIMIT 100
        """

        with (
            psycopg.connect(
                self._dsn,
                row_factory=dict_row,
            ) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(
                consulta,
                (id_foro, id_campus, id_campus),
            )
            filas = cursor.fetchall()

        return [
            PreguntaForo(
                id_pregunta=fila["id_pregunta"],
                id_foro=fila["id_foro"],
                id_usuario=fila["id_usuario"],
                autor=fila["autor"],
                id_campus=fila["id_campus"],
                contenido=fila["contenido"],
                fecha_creacion=fila["fecha_creacion"],
            )
            for fila in filas
        ]

    def listar_respuestas(
        self,
        id_pregunta: UUID,
    ) -> list[RespuestaForo]:
        consulta_validacion = """
            SELECT 1
            FROM pregunta AS p
            JOIN foro AS f
                ON f.id_foro = p.id_foro
            LEFT JOIN establecimiento AS e
                ON e.id_establecimiento = f.id_establecimiento
            WHERE p.id_pregunta = %s
              AND (
                  f.id_establecimiento IS NULL
                  OR e.activo = TRUE
              )
        """

        consulta_respuestas = """
            SELECT
                r.id_respuesta,
                r.id_pregunta,
                r.id_usuario,
                u.nombre AS autor,
                r.contenido,
                r.fecha_creacion
            FROM respuesta AS r
            JOIN usuario AS u
                ON u.id_usuario = r.id_usuario
            WHERE r.id_pregunta = %s
            ORDER BY
                r.fecha_creacion,
                r.id_respuesta
            LIMIT 100
        """

        with (
            psycopg.connect(
                self._dsn,
                row_factory=dict_row,
            ) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(
                consulta_validacion,
                (id_pregunta,),
            )

            if cursor.fetchone() is None:
                raise PreguntaNoEncontrada(
                    "Pregunta no encontrada"
                )

            cursor.execute(
                consulta_respuestas,
                (id_pregunta,),
            )
            filas = cursor.fetchall()

        return [
            RespuestaForo(
                id_respuesta=fila["id_respuesta"],
                id_pregunta=fila["id_pregunta"],
                id_usuario=fila["id_usuario"],
                autor=fila["autor"],
                contenido=fila["contenido"],
                fecha_creacion=fila["fecha_creacion"],
            )
            for fila in filas
        ]
