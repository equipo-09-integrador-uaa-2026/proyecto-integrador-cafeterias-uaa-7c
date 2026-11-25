
"""Pruebas de escrituras autorizadas con PostgreSQL simulado."""

from decimal import Decimal
from unittest.mock import MagicMock
from uuid import UUID

import pytest
from psycopg import IsolationLevel

from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.repositories.administracion import (
    RepositorioAdministracionPostgres,
)

DSN = "postgresql://ejemplo.invalid/db"

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
CATEGORIA = UUID("40000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")


def simular_conexion(
    monkeypatch: pytest.MonkeyPatch,
    *,
    autorizado: bool = True,
    resultados: list[dict | None] | None = None,
) -> tuple[MagicMock, MagicMock]:
    conexion = MagicMock()

    cursor = (
        conexion.__enter__
        .return_value.cursor
        .return_value.__enter__
        .return_value
    )

    cursor.fetchone.side_effect = [
        {"permitido": autorizado},
        *(resultados or []),
    ]

    def conectar(*args, **kwargs):
        assert args[0] == DSN
        assert "isolation_level" not in kwargs
        assert "row_factory" in kwargs
        return conexion

    monkeypatch.setattr(
        "cafeterias_api.repositories.administracion.psycopg.connect",
        conectar,
    )

    return conexion, cursor


def crear_repositorio() -> RepositorioAdministracionPostgres:
    return RepositorioAdministracionPostgres(
        DSN,
        id_usuario=USUARIO,
    )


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


def editar_producto_demo(
    repositorio: RepositorioAdministracionPostgres,
) -> bool:
    return repositorio.actualizar_producto(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        id_categoria=CATEGORIA,
        nombre="Molletes editados",
        descripcion="Descripcion actualizada",
        ingredientes=("Pan", "Queso"),
        alergenos="Leche",
        imagen_url=None,
    )


def test_crear_producto_y_menu_autorizados(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    _, cursor = simular_conexion(
        monkeypatch,
        resultados=[{"id_producto": PRODUCTO}],
    )

    resultado = crear_producto_demo(crear_repositorio())

    assert resultado == PRODUCTO

    llamadas = cursor.execute.call_args_list
    assert len(llamadas) == 3

    sql_permiso, parametros_permiso = llamadas[0].args
    sql_producto, parametros_producto = llamadas[1].args
    sql_menu, parametros_menu = llamadas[2].args

    assert "SELECT EXISTS" in sql_permiso
    assert parametros_permiso == (ESTABLECIMIENTO, USUARIO)

    assert "INSERT INTO producto" in sql_producto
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

    assert "Molletes DEMO" not in sql_producto


@pytest.mark.parametrize(
    ("precio", "disponible"),
    [
        (Decimal("42.00"), None),
        (None, False),
    ],
)
def test_actualizar_menu_autorizado(
    monkeypatch: pytest.MonkeyPatch,
    precio: Decimal | None,
    disponible: bool | None,
) -> None:
    _, cursor = simular_conexion(
        monkeypatch,
        resultados=[{"id_producto": PRODUCTO}],
    )

    resultado = crear_repositorio().actualizar_menu(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        precio=precio,
        disponible=disponible,
    )

    assert resultado is True

    llamadas = cursor.execute.call_args_list
    assert len(llamadas) == 2

    assert "SELECT EXISTS" in llamadas[0].args[0]

    sql, parametros = llamadas[1].args

    assert "UPDATE menu" in sql
    assert "COALESCE" in sql

    assert parametros == (
        precio,
        disponible,
        ESTABLECIMIENTO,
        PRODUCTO,
    )


def test_menu_inexistente(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    simular_conexion(
        monkeypatch,
        resultados=[None],
    )

    resultado = crear_repositorio().actualizar_menu(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        disponible=False,
    )

    assert resultado is False


def test_rechazar_actualizacion_vacia() -> None:
    with pytest.raises(ValueError, match="precio"):
        crear_repositorio().actualizar_menu(
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
        )


def test_editar_producto_no_compartido(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    _, cursor = simular_conexion(
        monkeypatch,
        resultados=[{"id_producto": PRODUCTO}],
    )

    actualizado = editar_producto_demo(crear_repositorio())

    assert actualizado is True

    llamadas = cursor.execute.call_args_list
    assert len(llamadas) == 2

    sql, parametros = llamadas[1].args

    assert "UPDATE producto AS p" in sql
    assert "AND EXISTS" in sql
    assert "AND NOT EXISTS" in sql

    assert parametros == (
        CATEGORIA,
        "Molletes editados",
        "Descripcion actualizada",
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
    simular_conexion(
        monkeypatch,
        resultados=[None],
    )

    assert editar_producto_demo(crear_repositorio()) is False


def test_error_en_menu_propaga_excepcion(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    conexion, cursor = simular_conexion(
        monkeypatch,
        resultados=[{"id_producto": PRODUCTO}],
    )

    cursor.execute.side_effect = [
        None,
        None,
        RuntimeError("Fallo simulado al insertar menu"),
    ]

    with pytest.raises(RuntimeError, match="Fallo simulado"):
        crear_producto_demo(crear_repositorio())

    assert cursor.execute.call_count == 3

    argumentos_salida = conexion.__exit__.call_args.args
    assert argumentos_salida[0] is RuntimeError


@pytest.mark.parametrize(
    "operacion",
    ["crear", "menu", "editar"],
)
def test_permiso_denegado_impide_escritura(
    monkeypatch: pytest.MonkeyPatch,
    operacion: str,
) -> None:
    _, cursor = simular_conexion(
        monkeypatch,
        autorizado=False,
    )

    repositorio = crear_repositorio()

    with pytest.raises(PermisoDenegado):
        if operacion == "crear":
            crear_producto_demo(repositorio)

        elif operacion == "menu":
            repositorio.actualizar_menu(
                id_establecimiento=ESTABLECIMIENTO,
                id_producto=PRODUCTO,
                disponible=False,
            )

        else:
            editar_producto_demo(repositorio)

    # Se consultan los permisos, pero no se ejecuta INSERT/UPDATE.
    assert cursor.execute.call_count == 1
    assert "SELECT EXISTS" in cursor.execute.call_args.args[0]


def test_repositorio_exige_uuid_de_usuario() -> None:
    with pytest.raises(TypeError, match="UUID"):
        RepositorioAdministracionPostgres(
            DSN,
            id_usuario="usuario-invalido",  # type: ignore[arg-type]
        )


def test_conexion_configura_aislamiento_serializable(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    conexion, _ = simular_conexion(
        monkeypatch,
        resultados=[{"id_producto": PRODUCTO}],
    )

    repositorio = crear_repositorio()
    crear_producto_demo(repositorio)

    assert (
        conexion.isolation_level
        is IsolationLevel.SERIALIZABLE
    )
