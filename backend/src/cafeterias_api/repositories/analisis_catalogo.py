"""Verificación SQL de ADMIN_GENERAL con una cuenta lectora restringida."""

from uuid import UUID

import psycopg


class RepositorioPermisosAnalisisPostgres:
    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def es_admin_general(self, id_usuario: UUID) -> bool:
        # La cuenta cafeterias_indicadores ya tiene SELECT sobre usuario_rol.
        with psycopg.connect(self._dsn, connect_timeout=5) as conexion:
            with conexion.cursor() as cursor:
                cursor.execute(
                    """
                    SELECT EXISTS(
                        SELECT 1 FROM usuario_rol
                        WHERE id_usuario = %s AND id_rol = 3
                    )
                    """,
                    (id_usuario,),
                )
                fila = cursor.fetchone()
                return bool(fila and fila[0])
