
"""Consulta de credenciales en PostgreSQL.

Este repositorio solo lee usuarios y hashes de contrasenas.
No almacena contrasenas en texto plano.
"""

from uuid import UUID

import psycopg
from psycopg.rows import dict_row


class RepositorioCredencialesPostgres:
    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def buscar_por_correo(
        self,
        correo: str,
    ) -> tuple[UUID, str] | None:
        consulta = """
            SELECT id_usuario, password_hash
            FROM usuario
            WHERE LOWER(correo) = LOWER(%s)
            LIMIT 2
        """

        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(consulta, (correo,))
            filas = cursor.fetchall()

        # El esquema actual no tiene UNIQUE en correo.
        # Si existen duplicados, se rechaza la autenticacion.
        if len(filas) != 1:
            return None

        fila = filas[0]
        return fila["id_usuario"], fila["password_hash"]
