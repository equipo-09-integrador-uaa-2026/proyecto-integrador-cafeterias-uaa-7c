
"""Prueba manual de integracion real del Issue #64.

SOLO para cafeterias_uaa_dev.
Crea un producto sintetico por ejecucion.
No implementa autenticacion ni expone endpoints HTTP.
"""

import os
from decimal import Decimal
from uuid import UUID

import psycopg
from psycopg.rows import dict_row

from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.repositories.administracion import (
    RepositorioAdministracionPostgres,
)
from cafeterias_api.repositories.permisos import (
    RepositorioPermisosPostgres,
)
from cafeterias_api.schemas.administracion import (
    MenuActualizarSolicitud,
    ProductoCrearSolicitud,
)
from cafeterias_api.services.administracion import (
    ServicioAdministracionCatalogo,
)

GESTOR = UUID("30000000-0000-4000-8000-000000000101")
OTRO_GESTOR = UUID("30000000-0000-4000-8000-000000000102")
ADMIN_GENERAL = UUID("30000000-0000-4000-8000-000000000103")
CONSUMIDOR = UUID("30000000-0000-4000-8000-000000000104")

ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO_INEXISTENTE = UUID(
    "20000000-0000-4000-8000-000000009999"
)
CATEGORIA = UUID("40000000-0000-4000-8000-000000000101")

NOMBRE_ROLLBACK = "PRODUCTO ROLLBACK DEMO ISSUE64"


def comprobar_base_desarrollo(dsn: str) -> None:
    with psycopg.connect(dsn) as conexion, conexion.cursor() as cursor:
        cursor.execute("SELECT current_database()")
        nombre = cursor.fetchone()[0]

    if nombre != "cafeterias_uaa_dev":
        raise RuntimeError(
            "Prueba detenida: la base no es cafeterias_uaa_dev"
        )


def main() -> None:
    dsn = os.environ.get("DATABASE_URL_WRITE")

    if not dsn:
        raise RuntimeError("Falta DATABASE_URL_WRITE")

    if os.environ.get("AUTORIZAR_PRUEBA_ESCRITURA") != "SI":
        raise RuntimeError(
            "Falta AUTORIZAR_PRUEBA_ESCRITURA=SI"
        )

    comprobar_base_desarrollo(dsn)

    permisos = RepositorioPermisosPostgres(dsn)
    repositorio = RepositorioAdministracionPostgres(
        dsn,
        id_usuario=GESTOR,
    )

    servicio = ServicioAdministracionCatalogo(
        repositorio,
        permisos,
    )

    # 1. Verificar las asignaciones reales de la base.
    assert permisos.puede_administrar(
        GESTOR, ESTABLECIMIENTO
    ) is True

    assert permisos.puede_administrar(
        OTRO_GESTOR, ESTABLECIMIENTO
    ) is False

    assert permisos.puede_administrar(
        ADMIN_GENERAL, ESTABLECIMIENTO
    ) is True

    assert permisos.puede_administrar(
        CONSUMIDOR, ESTABLECIMIENTO
    ) is False

    print("OK: permisos de los cuatro usuarios")

    solicitud = ProductoCrearSolicitud(
        id_establecimiento=ESTABLECIMIENTO,
        id_categoria=CATEGORIA,
        nombre="Producto DEMO Issue64",
        descripcion="Producto sintetico de integracion",
        ingredientes=["Pan", "Queso"],
        alergenos="Leche",
        precio_centavos=3550,
        disponible=True,
    )

    # 2. Un responsable sin asignacion no puede crear.
    try:
        servicio.registrar_producto(
            id_usuario=OTRO_GESTOR,
            solicitud=solicitud,
        )
    except PermisoDenegado:
        print("OK: operacion no autorizada rechazada")
    else:
        raise AssertionError(
            "ERROR: se permitio una escritura sin autorizacion"
        )

    # 3. El responsable asignado registra un producto.
    id_producto = servicio.registrar_producto(
        id_usuario=GESTOR,
        solicitud=solicitud,
    )

    print(f"OK: producto creado con UUID {id_producto}")

    # 4. Actualizar precio y disponibilidad.
    servicio.modificar_menu(
        id_usuario=GESTOR,
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=id_producto,
        solicitud=MenuActualizarSolicitud(
            precio_centavos=4200,
            disponible=False,
        ),
    )

    # 5. Consultar los datos persistidos.
    with (
        psycopg.connect(dsn, row_factory=dict_row) as conexion,
        conexion.cursor() as cursor,
    ):
        cursor.execute(
            """
            SELECT p.nombre, m.precio, m.disponible
            FROM producto AS p
            JOIN menu AS m ON m.id_producto = p.id_producto
            WHERE p.id_producto = %s
              AND m.id_establecimiento = %s
            """,
            (id_producto, ESTABLECIMIENTO),
        )
        fila = cursor.fetchone()

    if fila is None:
        raise AssertionError("El producto no fue persistido")

    assert fila["nombre"] == "Producto DEMO Issue64"
    assert fila["precio"] == Decimal("42.00")
    assert fila["disponible"] is False

    print("OK: precio y disponibilidad persistidos")

    # 6. Verificar rollback por establecimiento inexistente.
    try:
        repositorio.crear_producto(
            id_establecimiento=ESTABLECIMIENTO_INEXISTENTE,
            id_categoria=CATEGORIA,
            nombre=NOMBRE_ROLLBACK,
            descripcion="Prueba de rollback",
            ingredientes=("Pan",),
            alergenos="",
            imagen_url=None,
            precio=Decimal("10.00"),
            disponible=True,
        )
    except psycopg.errors.ForeignKeyViolation:
        print("OK: PostgreSQL rechazo la clave foranea")
    else:
        raise AssertionError(
            "La insercion con establecimiento inexistente no fallo"
        )

    # Comprobar que la primera insercion tambien se revirtio.
    with (
        psycopg.connect(dsn, row_factory=dict_row) as conexion,
        conexion.cursor() as cursor,
    ):
        cursor.execute(
            """
            SELECT COUNT(*) AS total
            FROM producto
            WHERE nombre = %s
            """,
            (NOMBRE_ROLLBACK,),
        )
        total = cursor.fetchone()["total"]

    assert total == 0, "La transaccion no hizo rollback"

    print("OK: rollback confirmado, sin producto huerfano")
    print("PRUEBA DE INTEGRACION REAL APROBADA")


if __name__ == "__main__":
    main()
