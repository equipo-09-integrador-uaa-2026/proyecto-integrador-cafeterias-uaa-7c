
"""Pruebas de consulta de permisos con PostgreSQL simulado."""

from unittest.mock import MagicMock
from uuid import UUID

import pytest

from cafeterias_api.repositories.permisos import (
    RepositorioPermisosPostgres,
)

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
DSN = "postgresql://ejemplo.invalid/db"


def preparar_consulta(
    monkeypatch: pytest.MonkeyPatch,
    resultado: dict | None,
) -> MagicMock:
    conexion = MagicMock()

    cursor = (
        conexion.__enter__
        .return_value.cursor
        .return_value.__enter__
        .return_value
    )
    cursor.fetchone.return_value = resultado

    def conectar(*args, **kwargs):
        assert args[0] == DSN
        assert "row_factory" in kwargs
        return conexion

    monkeypatch.setattr(
        "cafeterias_api.repositories.permisos.psycopg.connect",
        conectar,
    )

    return cursor


@pytest.mark.parametrize("permitido", [True, False])
def test_consultar_resultado_de_permisos(
    monkeypatch: pytest.MonkeyPatch,
    permitido: bool,
) -> None:
    cursor = preparar_consulta(
        monkeypatch,
        {"permitido": permitido},
    )

    repositorio = RepositorioPermisosPostgres(DSN)

    resultado = repositorio.puede_administrar(
        USUARIO,
        ESTABLECIMIENTO,
    )

    assert resultado is permitido

    sql, parametros = cursor.execute.call_args.args

    assert "FROM usuario AS u" in sql
    assert "usuario_rol" in sql
    assert "usuario_establecimiento" in sql
    assert "ur.id_rol = 3" in sql
    assert "ur.id_rol = 2" in sql
    assert "e.activo = TRUE" in sql

    assert parametros == (
        ESTABLECIMIENTO,
        USUARIO,
    )

    # Los identificadores no se insertan directamente en SQL.
    assert str(USUARIO) not in sql
    assert str(ESTABLECIMIENTO) not in sql


def test_respuesta_vacia_no_concede_permisos(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    preparar_consulta(monkeypatch, None)

    repositorio = RepositorioPermisosPostgres(DSN)

    assert repositorio.puede_administrar(
        USUARIO,
        ESTABLECIMIENTO,
    ) is False
