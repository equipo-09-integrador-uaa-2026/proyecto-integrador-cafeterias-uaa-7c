
"""Validar reautorizacion de escrituras del catalogo SEG-15."""

from decimal import Decimal
from unittest.mock import MagicMock
from uuid import UUID

import pytest
from psycopg import IsolationLevel

from cafeterias_api.domain.excepciones import (
    PermisoDenegado,
)
from cafeterias_api.repositories.administracion import (
    RepositorioAdministracionPostgres,
)
from cafeterias_api.repositories.permisos import (
    CONSULTA_PERMISO_ADMINISTRAR,
)

USUARIO = UUID(int=101)
ESTABLECIMIENTO = UUID(int=201)
PRODUCTO = UUID(int=301)
CATEGORIA = UUID(int=401)


@pytest.fixture
def entorno(monkeypatch):
    conexion = MagicMock()
    cursor = MagicMock()

    conexion.__enter__.return_value = conexion

    conexion.cursor.return_value.__enter__.return_value = (
        cursor
    )

    conectar = MagicMock(
        return_value=conexion
    )

    monkeypatch.setattr(
        "cafeterias_api.repositories.administracion.psycopg.connect",
        conectar,
    )

    repositorio = RepositorioAdministracionPostgres(
        "conexion-sintetica",
        id_usuario=USUARIO,
    )

    return repositorio, conexion, cursor


def ejecutar(repositorio, operacion):
    if operacion == "crear":
        return repositorio.crear_producto(
            id_establecimiento=ESTABLECIMIENTO,
            id_categoria=CATEGORIA,
            nombre="Producto SEG-15",
            descripcion="Producto sintetico",
            ingredientes=("Pan",),
            alergenos="Ninguno",
            imagen_url=None,
            precio=Decimal("35.00"),
            disponible=True,
        )

    if operacion == "editar":
        return repositorio.actualizar_producto(
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
            id_categoria=CATEGORIA,
            nombre="Producto editado",
            descripcion="Validacion sintetica",
            ingredientes=("Pan",),
            alergenos="Ninguno",
            imagen_url=None,
        )

    if operacion == "menu":
        return repositorio.actualizar_menu(
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
            precio=Decimal("42.00"),
            disponible=False,
        )

    if operacion == "imagen":
        return repositorio.actualizar_imagen_producto(
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
            imagen_url="/media/productos/demo.webp",
        )

    raise ValueError("Operacion desconocida")


@pytest.mark.parametrize(
    "operacion",
    ["crear", "editar", "menu", "imagen"],
)
@pytest.mark.parametrize(
    "fila_permiso",
    [
        {"permitido": False},
        None,
    ],
)
def test_permiso_denegado_antes_de_escritura(
    entorno,
    operacion,
    fila_permiso,
):
    repositorio, conexion, cursor = entorno

    cursor.fetchone.return_value = fila_permiso

    with pytest.raises(PermisoDenegado):
        ejecutar(
            repositorio,
            operacion,
        )

    assert (
        conexion.isolation_level
        == IsolationLevel.SERIALIZABLE
    )

    # Solo se ejecuta la consulta de autorizacion.
    cursor.execute.assert_called_once_with(
        CONSULTA_PERMISO_ADMINISTRAR,
        (
            ESTABLECIMIENTO,
            USUARIO,
        ),
    )

    # La transaccion termina con una excepcion.
    assert (
        conexion.__exit__.call_args.args[0]
        is PermisoDenegado
    )


@pytest.mark.parametrize(
    "operacion",
    ["crear", "editar", "menu", "imagen"],
)
def test_permiso_validado_en_transaccion(
    entorno,
    operacion,
):
    repositorio, conexion, cursor = entorno

    cursor.fetchone.side_effect = [
        {"permitido": True},
        {"id_producto": PRODUCTO},
    ]

    resultado = ejecutar(
        repositorio,
        operacion,
    )

    assert (
        conexion.isolation_level
        == IsolationLevel.SERIALIZABLE
    )

    primera_consulta = (
        cursor.execute.call_args_list[0]
    )

    assert primera_consulta.args == (
        CONSULTA_PERMISO_ADMINISTRAR,
        (
            ESTABLECIMIENTO,
            USUARIO,
        ),
    )

    if operacion == "crear":
        assert resultado == PRODUCTO
        assert cursor.execute.call_count == 3

    else:
        assert resultado is True
        assert cursor.execute.call_count == 2

    assert conexion.__exit__.call_args.args[0] is None
