
"""Escrituras del catalogo con autorizacion transaccional."""

from decimal import Decimal
from uuid import UUID

import psycopg
from psycopg import IsolationLevel
from psycopg.rows import dict_row

from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.repositories.permisos import (
    CONSULTA_PERMISO_ADMINISTRAR,
)


class RepositorioAdministracionPostgres:
    """Operaciones SQL autorizadas y transaccionales."""

    def __init__(
        self,
        dsn: str,
        *,
        id_usuario: UUID,
    ) -> None:
        if not isinstance(id_usuario, UUID):
            raise TypeError("id_usuario debe ser UUID")

        self._dsn = dsn
        self._id_usuario = id_usuario

    def _verificar_permiso(
        self,
        cursor: psycopg.Cursor,
        id_establecimiento: UUID,
    ) -> None:
        """Comprobar el permiso usando la transaccion actual."""

        cursor.execute(
            CONSULTA_PERMISO_ADMINISTRAR,
            (id_establecimiento, self._id_usuario),
        )
        fila = cursor.fetchone()

        if not fila or not fila["permitido"]:
            raise PermisoDenegado(
                "No tiene permiso para administrar este establecimiento"
            )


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
            self._conectar() as conexion,
            conexion.cursor() as cursor,
        ):
            self._verificar_permiso(
                cursor,
                id_establecimiento,
            )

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
            self._conectar() as conexion,
            conexion.cursor() as cursor,
        ):
            self._verificar_permiso(
                cursor,
                id_establecimiento,
            )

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
            self._conectar() as conexion,
            conexion.cursor() as cursor,
        ):
            self._verificar_permiso(
                cursor,
                id_establecimiento,
            )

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


    def actualizar_imagen_producto(
        self,
        *,
        id_establecimiento: UUID,
        id_producto: UUID,
        imagen_url: str,
    ) -> bool:
        """Actualizar solo la imagen de un producto editable."""

        consulta = """
            UPDATE producto AS p
            SET imagen_url = %s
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
            self._conectar() as conexion,
            conexion.cursor() as cursor,
        ):
            # Se revalidan los permisos dentro
            # de la misma transaccion de escritura.
            self._verificar_permiso(
                cursor,
                id_establecimiento,
            )

            cursor.execute(
                consulta,
                (
                    imagen_url,
                    id_producto,
                    id_establecimiento,
                    id_establecimiento,
                ),
            )

            fila = cursor.fetchone()

        return fila is not None

