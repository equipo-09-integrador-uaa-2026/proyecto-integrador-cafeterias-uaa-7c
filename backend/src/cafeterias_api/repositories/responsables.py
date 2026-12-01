
"""Persistencia de responsables de establecimientos - Issue #124."""

from uuid import UUID

import psycopg
from psycopg.rows import dict_row


class RepositorioResponsablesPostgres:
    """Acceso exclusivo mediante funciones SQL restringidas."""

    def __init__(self, dsn: str) -> None:
        if not dsn.strip():
            raise ValueError(
                "La conexion de responsables es obligatoria"
            )

        self._dsn = dsn

    def buscar_usuario(
        self,
        *,
        id_actor: UUID,
        correo: str,
    ) -> dict | None:
        consulta = """
            SELECT *
            FROM public.buscar_usuario_responsable(
                %s::uuid, %s::text
            )
        """

        with (
            psycopg.connect(
                self._dsn,
                row_factory=dict_row,
            ) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(consulta, (id_actor, correo))
            return cursor.fetchone()

    def listar_responsables(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
    ) -> list[dict]:
        consulta = """
            SELECT *
            FROM public.listar_responsables(
                %s::uuid, %s::uuid
            )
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
                (id_actor, id_establecimiento),
            )
            return cursor.fetchall()

    def asignar_responsable(
        self,
        *,
        id_actor: UUID,
        id_usuario: UUID,
        id_establecimiento: UUID,
    ) -> dict:
        consulta = """
            SELECT *
            FROM public.asignar_responsable(
                %s::uuid, %s::uuid, %s::uuid
            )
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
                (id_actor, id_usuario, id_establecimiento),
            )

            resultado = cursor.fetchone()

            if resultado is None:
                raise RuntimeError(
                    "No se obtuvo el responsable asignado"
                )

            return resultado

    def revocar_responsable(
        self,
        *,
        id_actor: UUID,
        id_usuario: UUID,
        id_establecimiento: UUID,
    ) -> None:
        consulta = """
            SELECT public.revocar_responsable(
                %s::uuid, %s::uuid, %s::uuid
            ) AS revocado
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
                (id_actor, id_usuario, id_establecimiento),
            )

            resultado = cursor.fetchone()

            if not resultado or resultado["revocado"] is not True:
                raise RuntimeError(
                    "No se confirmo la revocacion"
                )
