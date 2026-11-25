
"""Pruebas del repositorio de credenciales."""

from unittest.mock import MagicMock
from uuid import UUID

import pytest

from cafeterias_api.repositories.credenciales import (
    RepositorioCredencialesPostgres,
)

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
DSN = "postgresql://ejemplo.invalid/db"


@pytest.mark.parametrize(
    ("filas", "esperado"),
    [
        (
            [{"id_usuario": USUARIO, "password_hash": "hash-demo"}],
            (USUARIO, "hash-demo"),
        ),
        ([], None),
        (
            [
                {"id_usuario": USUARIO, "password_hash": "hash-1"},
                {"id_usuario": USUARIO, "password_hash": "hash-2"},
            ],
            None,
        ),
    ],
)
def test_buscar_credenciales(
    monkeypatch: pytest.MonkeyPatch,
    filas: list[dict],
    esperado: tuple[UUID, str] | None,
) -> None:
    conexion = MagicMock()

    cursor = (
        conexion.__enter__
        .return_value.cursor
        .return_value.__enter__
        .return_value
    )
    cursor.fetchall.return_value = filas

    monkeypatch.setattr(
        "cafeterias_api.repositories.credenciales.psycopg.connect",
        lambda *args, **kwargs: conexion,
    )

    repositorio = RepositorioCredencialesPostgres(DSN)

    resultado = repositorio.buscar_por_correo(
        "gestor.demo@example.invalid"
    )

    assert resultado == esperado

    sql, parametros = cursor.execute.call_args.args

    assert "LOWER(correo) = LOWER(%s)" in sql
    assert "LIMIT 2" in sql
    assert parametros == ("gestor.demo@example.invalid",)
    assert "gestor.demo@example.invalid" not in sql
