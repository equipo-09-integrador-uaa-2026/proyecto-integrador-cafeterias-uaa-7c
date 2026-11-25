
"""Pruebas de operaciones de escritura con conexion simulada."""

from decimal import Decimal
from unittest.mock import MagicMock
from uuid import UUID

import pytest

from cafeterias_api.repositories.administracion import (
    RepositorioAdministracionPostgres,
)

DSN = "postgresql://ejemplo.invalid/db"

ESTABLECIMIENTO = UUID(
    "20000000-0000-4000-8000-000000000101"
)
CATEGORIA = UUID(
    "40000000-0000-4000-8000-000000000101"
)
PRODUCTO = UUID(
    "50000000-0000-4000-8000-000000000101"
)


def simular_conexion(
    monkeypatch: pytest.MonkeyPatch,
) -> tuple[MagicMock, MagicMock]:
    """Sustituir psycopg.connect por una conexion simulada."""

    conexion = MagicMock()

    cursor = (
        conexion.__enter__
        .return_value.cursor
        .return_value.__enter__
        .return_value
    )

    def conectar(*args, **kwargs):
        assert args[0] == DSN
        assert "row_factory" in kwargs
        return conexion

    monkeypatch.setattr(
        "cafeterias_api.repositories.administracion.psycopg.connect",
        conectar,
    )

    return conexion, cursor


def crear_producto_demo(
    repositorio: RepositorioAdministracionPostgres,
) -> UUID:
    return repositorio.crear_producto(
        id_establecimiento=ESTABLECIMIENTO,
        id_categoria=CATEGORIA,
        nombre="Molletes DEMO",
        descripcion="Producto sintetico",
        ingredientes=("Pan", "Frijoles", "Queso"),
        alergenos="Leche",
        imagen_url=None,
        precio=Decimal("35.50"),
        disponible=True,
    )


def test_crear_producto_y_menu(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.return_value = {
        "id_producto": PRODUCTO
    }

    repositorio = RepositorioAdministracionPostgres(DSN)
    resultado = crear_producto_demo(repositorio)

    assert resultado == PRODUCTO

    llamadas = cursor.execute.call_args_list
    assert len(llamadas) == 2

    sql_producto, parametros_producto = llamadas[0].args
    sql_menu, parametros_menu = llamadas[1].args

    assert "INSERT INTO producto" in sql_producto
    assert "RETURNING id_producto" in sql_producto

    assert parametros_producto == (
        CATEGORIA,
        "Molletes DEMO",
        "Producto sintetico",
        "Pan, Frijoles, Queso",
        "Leche",
        None,
    )

    assert "INSERT INTO menu" in sql_menu
    assert parametros_menu == (
        ESTABLECIMIENTO,
        PRODUCTO,
        Decimal("35.50"),
        True,
    )

    # Los valores del usuario no forman parte del texto SQL.
    assert "Molletes DEMO" not in sql_producto


def test_actualizar_precio_del_menu(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.return_value = {
        "id_producto": PRODUCTO
    }

    repositorio = RepositorioAdministracionPostgres(DSN)

    resultado = repositorio.actualizar_menu(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        precio=Decimal("42.00"),
    )

    assert resultado is True

    sql, parametros = cursor.execute.call_args.args

    assert "UPDATE menu" in sql
    assert "COALESCE" in sql
    assert "actualizado_en" in sql
    assert "WHERE id_establecimiento = %s" in sql

    assert parametros == (
        Decimal("42.00"),
        None,
        ESTABLECIMIENTO,
        PRODUCTO,
    )


def test_actualizar_disponibilidad(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.return_value = {
        "id_producto": PRODUCTO
    }

    repositorio = RepositorioAdministracionPostgres(DSN)

    resultado = repositorio.actualizar_menu(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        disponible=False,
    )

    assert resultado is True

    parametros = cursor.execute.call_args.args[1]

    assert parametros == (
        None,
        False,
        ESTABLECIMIENTO,
        PRODUCTO,
    )


def test_menu_inexistente(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.return_value = None

    repositorio = RepositorioAdministracionPostgres(DSN)

    resultado = repositorio.actualizar_menu(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        disponible=False,
    )

    assert resultado is False


def test_rechazar_actualizacion_sin_cambios() -> None:
    repositorio = RepositorioAdministracionPostgres(DSN)

    with pytest.raises(ValueError, match="precio"):
        repositorio.actualizar_menu(
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
        )


def test_error_en_menu_propaga_excepcion(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    conexion, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.return_value = {
        "id_producto": PRODUCTO
    }

    cursor.execute.side_effect = [
        None,
        RuntimeError("Fallo simulado al insertar menu"),
    ]

    repositorio = RepositorioAdministracionPostgres(DSN)

    with pytest.raises(RuntimeError, match="Fallo simulado"):
        crear_producto_demo(repositorio)

    # El gestor de conexion recibe la excepcion.
    # Psycopg real realiza rollback en este caso.
    argumentos_salida = conexion.__exit__.call_args.args
    assert argumentos_salida[0] is RuntimeError


def test_editar_producto_no_compartido(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.return_value = {
        "id_producto": PRODUCTO
    }

    repositorio = RepositorioAdministracionPostgres(DSN)

    actualizado = repositorio.actualizar_producto(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        id_categoria=CATEGORIA,
        nombre="Producto editado",
        descripcion="Nueva descripcion",
        ingredientes=("Pan", "Queso"),
        alergenos="Leche",
        imagen_url=None,
    )

    assert actualizado is True

    sql, parametros = cursor.execute.call_args.args

    assert "UPDATE producto AS p" in sql
    assert "AND EXISTS" in sql
    assert "AND NOT EXISTS" in sql

    assert parametros == (
        CATEGORIA,
        "Producto editado",
        "Nueva descripcion",
        "Pan, Queso",
        "Leche",
        None,
        PRODUCTO,
        ESTABLECIMIENTO,
        ESTABLECIMIENTO,
    )


def test_edicion_no_realizada(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.return_value = None

    repositorio = RepositorioAdministracionPostgres(DSN)

    actualizado = repositorio.actualizar_producto(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        id_categoria=CATEGORIA,
        nombre="Producto editado",
        descripcion="Nueva descripcion",
        ingredientes=("Pan",),
        alergenos="",
        imagen_url=None,
    )

    assert actualizado is False
