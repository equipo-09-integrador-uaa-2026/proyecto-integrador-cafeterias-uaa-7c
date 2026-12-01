
"""Persistencia de registro publico de usuarios en PostgreSQL."""

from uuid import UUID

import psycopg
from psycopg.rows import dict_row


class RepositorioRegistroPostgres:
    """Crear usuarios generales mediante una funcion SQL restringida."""

    def __init__(self, dsn: str) -> None:
        if not dsn.strip():
            raise ValueError(
                "La conexion de registro es obligatoria"
            )

        self._dsn = dsn

    def crear_usuario(
        self,
        nombre: str,
        correo: str,
        password_hash: str,
        id_campus_origen: int | None,
    ) -> UUID:
        """Registrar usuario y rol general en una sola transaccion."""

        consulta = """
            SELECT public.registrar_usuario_general(
                %s::varchar,
                %s::varchar,
                %s::text,
                %s::smallint
            ) AS id_usuario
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
                (
                    nombre,
                    correo,
                    password_hash,
                    id_campus_origen,
                ),
            )

            resultado = cursor.fetchone()

            if resultado is None:
                raise RuntimeError(
                    "No se obtuvo el identificador del usuario"
                )

            return resultado["id_usuario"]
