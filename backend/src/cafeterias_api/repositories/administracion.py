
"""Operaciones de escritura del catalogo en PostgreSQL.

Este repositorio no expone endpoints HTTP ni autentica usuarios.
La autorizacion se implementara en la capa de servicios.
"""

from decimal import Decimal
from uuid import UUID

import psycopg
from psycopg.rows import dict_row


class RepositorioAdministracionPostgres:
    """Acceso transaccional a las tablas producto y menu."""

    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def crear_producto(
        self,
        *,
        id_establecimiento: UUID,
        id_categoria: UUID,
        nombre: str,
        descripcion: str,
        ingredientes: tuple[str, ...],
        alergenos: str,
        imagen_url: str | None,
        precio: Decimal,
        disponible: bool,
    ) -> UUID:
        """Crear producto y asociarlo al menu en una transaccion."""

        consulta_producto = """
            INSERT INTO producto (
                id_categoria,
                nombre,
                descripcion,
                ingredientes,
                alergenos,
                imagen_url
            )
            VALUES (%s, %s, %s, %s, %s, %s)
            RETURNING id_producto
        """

        consulta_menu = """
            INSERT INTO menu (
                id_establecimiento,
                id_producto,
                precio,
                disponible
            )
            VALUES (%s, %s, %s, %s)
        """

        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(
                consulta_producto,
                (
                    id_categoria,
                    nombre,
                    descripcion,
                    ", ".join(ingredientes),
                    alergenos,
                    imagen_url,
                ),
            )

            fila = cursor.fetchone()

            if fila is None:
                raise RuntimeError(
                    "No se obtuvo el identificador del producto"
                )

            id_producto: UUID = fila["id_producto"]

            cursor.execute(
                consulta_menu,
                (
                    id_establecimiento,
                    id_producto,
                    precio,
                    disponible,
                ),
            )

        return id_producto

    def actualizar_menu(
        self,
        *,
        id_establecimiento: UUID,
        id_producto: UUID,
        precio: Decimal | None = None,
        disponible: bool | None = None,
    ) -> bool:
        """Actualizar el menu de un establecimiento especifico."""

        if precio is None and disponible is None:
            raise ValueError(
                "Debe proporcionar precio o disponibilidad"
            )

        consulta = """
            UPDATE menu
            SET precio = COALESCE(%s, precio),
                disponible = COALESCE(%s, disponible),
                actualizado_en = CURRENT_TIMESTAMP
            WHERE id_establecimiento = %s
              AND id_producto = %s
            RETURNING id_producto
        """

        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(
                consulta,
                (
                    precio,
                    disponible,
                    id_establecimiento,
                    id_producto,
                ),
            )

            fila = cursor.fetchone()

        return fila is not None


    def actualizar_producto(
        self,
        *,
        id_establecimiento: UUID,
        id_producto: UUID,
        id_categoria: UUID,
        nombre: str,
        descripcion: str,
        ingredientes: tuple[str, ...],
        alergenos: str,
        imagen_url: str | None,
    ) -> bool:
        """Editar datos generales solo si el producto no es compartido."""

        consulta = """
            UPDATE producto AS p
            SET id_categoria = %s,
                nombre = %s,
                descripcion = %s,
                ingredientes = %s,
                alergenos = %s,
                imagen_url = %s
            WHERE p.id_producto = %s
              AND EXISTS (
                  SELECT 1
                  FROM menu AS m
                  WHERE m.id_producto = p.id_producto
                    AND m.id_establecimiento = %s
              )
              AND NOT EXISTS (
                  SELECT 1
                  FROM menu AS otro
                  WHERE otro.id_producto = p.id_producto
                    AND otro.id_establecimiento <> %s
              )
            RETURNING p.id_producto
        """

        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(
                consulta,
                (
                    id_categoria,
                    nombre,
                    descripcion,
                    ", ".join(ingredientes),
                    alergenos,
                    imagen_url,
                    id_producto,
                    id_establecimiento,
                    id_establecimiento,
                ),
            )
            fila = cursor.fetchone()

        return fila is not None