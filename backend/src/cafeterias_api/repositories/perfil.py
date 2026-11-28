
"""Consultas del perfil autenticado con PostgreSQL."""

from typing import Protocol
from uuid import UUID

import psycopg
from psycopg.rows import dict_row

from cafeterias_api.domain.perfil import PerfilUsuario


class RepositorioPerfil(Protocol):
    def obtener(
        self,
        id_usuario: UUID,
    ) -> PerfilUsuario | None: ...


class RepositorioPerfilPostgres:
    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def obtener(
        self,
        id_usuario: UUID,
    ) -> PerfilUsuario | None:
        with (
            psycopg.connect(
                self._dsn,
                row_factory=dict_row,
            ) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(
                """
                SELECT id_usuario, nombre
                FROM public.usuario
                WHERE id_usuario = %s
                """,
                (id_usuario,),
            )

            usuario = cursor.fetchone()

            if usuario is None:
                return None

            cursor.execute(
                """
                SELECT r.nombre
                FROM public.usuario_rol AS ur
                JOIN public.rol AS r
                  ON r.id_rol = ur.id_rol
                WHERE ur.id_usuario = %s
                ORDER BY r.id_rol
                """,
                (id_usuario,),
            )

            roles = tuple(
                fila["nombre"]
                for fila in cursor.fetchall()
            )

            if "ADMIN_GENERAL" in roles:
                cursor.execute(
                    """
                    SELECT id_establecimiento
                    FROM public.establecimiento
                    WHERE activo = TRUE
                    ORDER BY id_establecimiento
                    """
                )

                establecimientos = tuple(
                    fila["id_establecimiento"]
                    for fila in cursor.fetchall()
                )

            elif "ADMIN_ESTABLECIMIENTO" in roles:
                cursor.execute(
                    """
                    SELECT ue.id_establecimiento
                    FROM public.usuario_establecimiento AS ue
                    JOIN public.establecimiento AS e
                      ON e.id_establecimiento =
                         ue.id_establecimiento
                    WHERE ue.id_usuario = %s
                      AND e.activo = TRUE
                    ORDER BY ue.id_establecimiento
                    """,
                    (id_usuario,),
                )

                establecimientos = tuple(
                    fila["id_establecimiento"]
                    for fila in cursor.fetchall()
                )

            else:
                establecimientos = ()

        return PerfilUsuario(
            id_usuario=usuario["id_usuario"],
            nombre=usuario["nombre"],
            roles=roles,
            establecimientos=establecimientos,
        )
