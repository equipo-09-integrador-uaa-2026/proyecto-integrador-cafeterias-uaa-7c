"""Sincronización de referencias PostgreSQL para INT-04."""

from uuid import UUID

from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.repositories.permisos import RepositorioPermisosPostgres

import psycopg

from cafeterias_api.repositories.conexiones_distribuidas import (
    obtener_dsn,
    obtener_dsn_fragmento,
)


def sincronizar_catalogo(
    nodo: str,
    id_establecimiento: UUID,
) -> None:
    """Actualizar productos y menú desde el nodo central."""

    dsn_origen = obtener_dsn("DATABASE_URL_N0")

    dsn_destino = obtener_dsn_fragmento(
        "DATABASE_URL_SYNC",
        nodo,
    )

    with (
        psycopg.connect(dsn_origen) as origen,
        psycopg.connect(dsn_destino) as destino,
        origen.cursor() as lectura,
        destino.cursor() as escritura,
    ):
        origen.execute(
            "SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY"
        )

        # Sincronizar categorías utilizadas por el establecimiento.
        lectura.execute(
            """
            SELECT DISTINCT c.id_categoria, c.nombre
            FROM categoria AS c
            JOIN producto AS p
                ON p.id_categoria = c.id_categoria
            JOIN menu AS m
                ON m.id_producto = p.id_producto
            WHERE m.id_establecimiento = %s
            """,
            (id_establecimiento,),
        )

        categorias = lectura.fetchall()

        escritura.executemany(
            """
            INSERT INTO categoria (id_categoria, nombre)
            VALUES (%s, %s)
            ON CONFLICT (id_categoria)
            DO UPDATE SET nombre = EXCLUDED.nombre
            """,
            categorias,
        )

        # Sincronizar productos.
        lectura.execute(
            """
            SELECT
                p.id_producto,
                p.id_categoria,
                p.nombre,
                p.descripcion,
                p.ingredientes,
                p.alergenos,
                p.imagen_url
            FROM producto AS p
            JOIN menu AS m
                ON m.id_producto = p.id_producto
            WHERE m.id_establecimiento = %s
            """,
            (id_establecimiento,),
        )

        productos = lectura.fetchall()

        escritura.executemany(
            """
            INSERT INTO producto (
                id_producto,
                id_categoria,
                nombre,
                descripcion,
                ingredientes,
                alergenos,
                imagen_url
            )
            VALUES (%s, %s, %s, %s, %s, %s, %s)
            ON CONFLICT (id_producto)
            DO UPDATE SET
                id_categoria = EXCLUDED.id_categoria,
                nombre = EXCLUDED.nombre,
                descripcion = EXCLUDED.descripcion,
                ingredientes = EXCLUDED.ingredientes,
                alergenos = EXCLUDED.alergenos,
                imagen_url = EXCLUDED.imagen_url
            """,
            productos,
        )

        # Sincronizar precios y disponibilidad.
        lectura.execute(
            """
            SELECT
                id_establecimiento,
                id_producto,
                precio,
                disponible,
                actualizado_en
            FROM menu
            WHERE id_establecimiento = %s
            """,
            (id_establecimiento,),
        )

        menus = lectura.fetchall()

        escritura.executemany(
            """
            INSERT INTO menu (
                id_establecimiento,
                id_producto,
                precio,
                disponible,
                actualizado_en
            )
            VALUES (%s, %s, %s, %s, %s)
            ON CONFLICT (
                id_establecimiento,
                id_producto
            )
            DO UPDATE SET
                precio = EXCLUDED.precio,
                disponible = EXCLUDED.disponible,
                actualizado_en = EXCLUDED.actualizado_en
            WHERE menu.actualizado_en
                <= EXCLUDED.actualizado_en
            """,
            menus,
        )

def sincronizar_usuario(
    nodo: str,
    id_usuario: UUID,
) -> None:
    """Sincronizar la referencia de un usuario desde N0."""

    dsn_origen = obtener_dsn(
        "DATABASE_URL_SYNC_N0"
    )

    dsn_destino = obtener_dsn_fragmento(
        "DATABASE_URL_SYNC",
        nodo,
    )

    with (
        psycopg.connect(dsn_origen) as origen,
        psycopg.connect(dsn_destino) as destino,
        origen.cursor() as lectura,
        destino.cursor() as escritura,
    ):
        lectura.execute(
            """
            SELECT
                id_usuario,
                nombre,
                correo,
                id_campus_origen,
                fecha_registro
            FROM usuario
            WHERE id_usuario = %s
            """,
            (id_usuario,),
        )

        usuario = lectura.fetchone()

        if usuario is None:
            raise ValueError(
                "El usuario no existe en el nodo central"
            )

        escritura.execute(
            """
            INSERT INTO usuario (
                id_usuario,
                nombre,
                correo,
                id_campus_origen,
                fecha_registro,
                password_hash
            )
            VALUES (%s, %s, %s, %s, %s, '!')
            ON CONFLICT (id_usuario)
            DO UPDATE SET
                nombre = EXCLUDED.nombre,
                correo = EXCLUDED.correo,
                id_campus_origen =
                    EXCLUDED.id_campus_origen
            """,
            usuario,
        )

def sincronizar_permiso(nodo: str, id_usuario: UUID, id_establecimiento: UUID) -> None:
    """Autorizar en N0 y actualizar la referencia local del actor.

    No concede acceso si N0 no confirma el permiso. No replica credenciales.
    """
    central = obtener_dsn("DATABASE_URL_SYNC_N0")
    if not RepositorioPermisosPostgres(central).puede_administrar(
        id_usuario, id_establecimiento
    ):
        raise PermisoDenegado("Sin permiso sobre el establecimiento")
    sincronizar_usuario(nodo, id_usuario)
    with (
        psycopg.connect(central) as origen,
        psycopg.connect(obtener_dsn_fragmento("DATABASE_URL_SYNC", nodo)) as destino,
        origen.cursor() as lectura,
        destino.cursor() as escritura,
    ):
        origen.execute("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
        lectura.execute("SELECT id_rol, fecha_asignacion FROM usuario_rol WHERE id_usuario = %s", (id_usuario,))
        roles = lectura.fetchall()
        lectura.execute("SELECT fecha_asignacion FROM usuario_establecimiento WHERE id_usuario = %s AND id_establecimiento = %s", (id_usuario, id_establecimiento))
        asignacion = lectura.fetchone()
        ids = [r[0] for r in roles]
        if 3 not in ids and not (2 in ids and asignacion):
            raise PermisoDenegado("Sin permiso vigente sobre el establecimiento")
        escritura.execute("DELETE FROM usuario_rol WHERE id_usuario = %s AND NOT (id_rol = ANY(%s::smallint[]))", (id_usuario, ids))
        escritura.executemany("INSERT INTO usuario_rol (id_usuario, id_rol, fecha_asignacion) VALUES (%s, %s, %s) ON CONFLICT (id_usuario, id_rol) DO NOTHING", [(id_usuario, rol, fecha) for rol, fecha in roles])
        if asignacion:
            escritura.execute("""
                INSERT INTO usuario_establecimiento (id_usuario, id_establecimiento, fecha_asignacion)
                SELECT %s::uuid, %s::uuid, %s::timestamptz
                WHERE NOT EXISTS (SELECT 1 FROM usuario_establecimiento WHERE id_usuario = %s AND id_establecimiento = %s)
                ON CONFLICT DO NOTHING
            """, (id_usuario, id_establecimiento, asignacion[0], id_usuario, id_establecimiento))
        else:
            escritura.execute("DELETE FROM usuario_establecimiento WHERE id_usuario = %s AND id_establecimiento = %s", (id_usuario, id_establecimiento))
