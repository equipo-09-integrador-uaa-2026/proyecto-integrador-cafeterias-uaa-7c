"""El rol global se verifica en PostgreSQL con un SELECT parametrizado."""

from unittest.mock import MagicMock
from uuid import UUID

from cafeterias_api.repositories import analisis_catalogo

ACTOR = UUID("30000000-0000-4000-8000-000000000101")


def test_verifica_admin_general_en_usuario_rol(monkeypatch) -> None:
    conexion = MagicMock()
    cursor = MagicMock()
    conexion.__enter__.return_value = conexion
    conexion.cursor.return_value.__enter__.return_value = cursor
    cursor.fetchone.return_value = (True,)
    monkeypatch.setattr(
        analisis_catalogo.psycopg,
        "connect",
        lambda *args, **kwargs: conexion,
    )
    repo = analisis_catalogo.RepositorioPermisosAnalisisPostgres("dsn-prueba")
    assert repo.es_admin_general(ACTOR) is True
    sql, parametros = cursor.execute.call_args.args
    assert "usuario_rol" in sql
    assert "id_rol = 3" in sql
    assert parametros == (ACTOR,)


def test_usuario_sin_rol_admin_general(monkeypatch) -> None:
    conexion = MagicMock()
    cursor = MagicMock()
    conexion.__enter__.return_value = conexion
    conexion.cursor.return_value.__enter__.return_value = cursor
    cursor.fetchone.return_value = (False,)
    monkeypatch.setattr(
        analisis_catalogo.psycopg,
        "connect",
        lambda *args, **kwargs: conexion,
    )
    repo = analisis_catalogo.RepositorioPermisosAnalisisPostgres("dsn-prueba")
    assert repo.es_admin_general(ACTOR) is False