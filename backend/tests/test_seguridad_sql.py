
"""Pruebas de parametrizacion y resistencia a inyeccion SQL."""

from decimal import Decimal
from unittest.mock import MagicMock
from uuid import UUID

import pytest

from cafeterias_api.repositories.administracion import (
    RepositorioAdministracionPostgres,
)
from cafeterias_api.repositories.credenciales import (
    RepositorioCredencialesPostgres,
)
from cafeterias_api.repositories.permisos import (
    RepositorioPermisosPostgres,
)
from cafeterias_api.repositories.postgresql import (
    RepositorioAlimentosPostgres,
)

DSN = "postgresql://prueba.invalid/db"
USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
CATEGORIA = UUID("40000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")


def simular_sql(
    monkeypatch: pytest.MonkeyPatch,
    modulo: str,
) -> MagicMock:
    conexion = MagicMock()

    cursor = (
        conexion.__enter__
        .return_value.cursor
        .return_value.__enter__
        .return_value
    )

    monkeypatch.setattr(
        f"{modulo}.psycopg.connect",
        lambda *args, **kwargs: conexion,
    )

    return cursor


@pytest.mark.parametrize(
    "nombre",
    [
        "Molletes'); DROP TABLE producto; --",
        "' OR '1'='1",
        "Texto con %s y comillas simples '",
    ],
)
def test_sql_escritura_parametrizada(
    monkeypatch: pytest.MonkeyPatch,
    nombre: str,
) -> None:
    cursor = simular_sql(
        monkeypatch,
        "cafeterias_api.repositories.administracion",
    )

    cursor.fetchone.side_effect = [
        {"permitido": True},
        {"id_producto": PRODUCTO},
    ]

    repositorio = RepositorioAdministracionPostgres(
        DSN,
        id_usuario=USUARIO,
    )

    resultado = repositorio.crear_producto(
        id_establecimiento=ESTABLECIMIENTO,
        id_categoria=CATEGORIA,
        nombre=nombre,
        descripcion="Producto sintetico",
        ingredientes=("Pan",),
        alergenos="",
        imagen_url=None,
        precio=Decimal("35.50"),
        disponible=True,
    )

    assert resultado == PRODUCTO

    llamadas = cursor.execute.call_args_list
    assert len(llamadas) == 3

    sql_producto, parametros = llamadas[1].args

    assert "INSERT INTO producto" in sql_producto
    assert "VALUES (%s, %s, %s, %s, %s, %s)" in sql_producto

    # El contenido proporcionado NO se concatena al SQL.
    assert nombre not in sql_producto

    # Se envia como dato, mediante parametros Psycopg.
    assert parametros[1] == nombre

    assert all(
        nombre not in llamada.args[0]
        for llamada in llamadas
    )


def test_sql_login_parametrizado(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    cursor = simular_sql(
        monkeypatch,
        "cafeterias_api.repositories.credenciales",
    )

    cursor.fetchall.return_value = []

    correo = "prueba' OR '1'='1' --"

    repositorio = RepositorioCredencialesPostgres(DSN)
    resultado = repositorio.buscar_por_correo(correo)

    assert resultado is None

    sql, parametros = cursor.execute.call_args.args

    assert "LOWER(correo) = LOWER(%s)" in sql
    assert correo not in sql
    assert parametros == (correo,)


def test_sql_lectura_utiliza_identificadores_parametrizados(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    cursor = simular_sql(
        monkeypatch,
        "cafeterias_api.repositories.postgresql",
    )

    cursor.fetchall.return_value = []

    repositorio = RepositorioAlimentosPostgres(DSN)

    resultado = repositorio.obtener(
        id_campus=1,
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
    )

    assert resultado is None

    sql, parametros = cursor.execute.call_args.args

    assert "cf.id_campus = %s" in sql
    assert "m.id_establecimiento = %s" in sql
    assert "p.id_producto = %s" in sql

    assert parametros == (
        1,
        ESTABLECIMIENTO,
        PRODUCTO,
    )

    assert str(ESTABLECIMIENTO) not in sql
    assert str(PRODUCTO) not in sql


def test_sql_permisos_parametrizados(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    cursor = simular_sql(
        monkeypatch,
        "cafeterias_api.repositories.permisos",
    )

    cursor.fetchone.return_value = {"permitido": False}

    repositorio = RepositorioPermisosPostgres(DSN)

    assert repositorio.puede_administrar(
        USUARIO,
        ESTABLECIMIENTO,
    ) is False

    sql, parametros = cursor.execute.call_args.args

    assert "SELECT EXISTS" in sql
    assert parametros == (
        ESTABLECIMIENTO,
        USUARIO,
    )

    assert str(USUARIO) not in sql
    assert str(ESTABLECIMIENTO) not in sql
