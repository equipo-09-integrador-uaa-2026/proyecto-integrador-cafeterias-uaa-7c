
"""Consulta de permisos de administracion en PostgreSQL."""

from uuid import UUID

import psycopg
from psycopg.rows import dict_row


class RepositorioPermisosPostgres:
    """Verifica roles y asignaciones de establecimientos."""

    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def puede_administrar(
        self,
        id_usuario: UUID,
        id_establecimiento: UUID,
    ) -> bool:
        consulta = """
            SELECT EXISTS (
                SELECT 1
                FROM usuario AS u
                JOIN usuario_rol AS ur
                  ON ur.id_usuario = u.id_usuario
                JOIN establecimiento AS e
                  ON e.id_establecimiento = %s
                 AND e.activo = TRUE
                WHERE u.id_usuario = %s
                  AND (
                    ur.id_rol = 3
                    OR (
                        ur.id_rol = 2
                        AND EXISTS (
                            SELECT 1
                            FROM usuario_establecimiento AS ue
                            WHERE ue.id_usuario = u.id_usuario
                              AND ue.id_establecimiento =
                                  e.id_establecimiento
                        )
                    )
                  )
            ) AS permitido
        """

        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(
                consulta,
                (id_establecimiento, id_usuario),
            )
            fila = cursor.fetchone()

        return bool(fila and fila["permitido"])
