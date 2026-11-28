
"""Pruebas de consultas del perfil PostgreSQL."""

from unittest.mock import MagicMock
from uuid import UUID

import pytest

from cafeterias_api.repositories.perfil import (
    RepositorioPerfilPostgres,
)

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")


def simular_conexion(monkeypatch: pytest.MonkeyPatch):
    conexion = MagicMock()

    cursor = (
        conexion.__enter__
        .return_value.cursor
        .return_value.__enter__
        .return_value
    )

    monkeypatch.setattr(
        "cafeterias_api.repositories.perfil.psycopg.connect",
        lambda *args, **kwargs: conexion,
    )

    return cursor


def test_perfil_gestor_con_asignacion(monkeypatch) -> None:
    cursor = simular_conexion(monkeypatch)

    cursor.fetchone.return_value = {
        "id_usuario": USUARIO,
        "nombre": "Gestor",
    }

    cursor.fetchall.side_effect = [
        [
            {"nombre": "USUARIO_GENERAL"},
            {"nombre": "ADMIN_ESTABLECIMIENTO"},
        ],
        [
            {"id_establecimiento": ESTABLECIMIENTO},
        ],
    ]

    repositorio = RepositorioPerfilPostgres("dsn-prueba")
    perfil = repositorio.obtener(USUARIO)

    assert perfil is not None
    assert perfil.roles == (
        "USUARIO_GENERAL",
        "ADMIN_ESTABLECIMIENTO",
    )
    assert perfil.establecimientos == (ESTABLECIMIENTO,)

    llamadas = cursor.execute.call_args_list

    assert len(llamadas) == 3
    assert llamadas[0].args[1] == (USUARIO,)
    assert llamadas[1].args[1] == (USUARIO,)
    assert llamadas[2].args[1] == (USUARIO,)

    assert "e.activo = TRUE" in llamadas[2].args[0]
    assert "password_hash" not in llamadas[0].args[0]


def test_usuario_general_no_consulta_asignaciones(
    monkeypatch,
) -> None:
    cursor = simular_conexion(monkeypatch)

    cursor.fetchone.return_value = {
        "id_usuario": USUARIO,
        "nombre": "Consumidor",
    }
    cursor.fetchall.return_value = [
        {"nombre": "USUARIO_GENERAL"},
    ]

    perfil = RepositorioPerfilPostgres(
        "dsn-prueba"
    ).obtener(USUARIO)

    assert perfil is not None
    assert perfil.roles == ("USUARIO_GENERAL",)
    assert perfil.establecimientos == ()
    assert cursor.execute.call_count == 2


def test_administrador_general_ve_establecimientos_activos(
    monkeypatch,
) -> None:
    cursor = simular_conexion(monkeypatch)

    cursor.fetchone.return_value = {
        "id_usuario": USUARIO,
        "nombre": "Administrador",
    }
    cursor.fetchall.side_effect = [
        [{"nombre": "ADMIN_GENERAL"}],
        [{"id_establecimiento": ESTABLECIMIENTO}],
    ]

    perfil = RepositorioPerfilPostgres(
        "dsn-prueba"
    ).obtener(USUARIO)

    assert perfil is not None
    assert perfil.roles == ("ADMIN_GENERAL",)
    assert perfil.establecimientos == (ESTABLECIMIENTO,)
    assert cursor.execute.call_count == 3
    assert "activo = TRUE" in (
        cursor.execute.call_args_list[2].args[0]
    )


def test_usuario_inexistente_no_consulta_roles(
    monkeypatch,
) -> None:
    cursor = simular_conexion(monkeypatch)
    cursor.fetchone.return_value = None

    perfil = RepositorioPerfilPostgres(
        "dsn-prueba"
    ).obtener(USUARIO)

    assert perfil is None
    assert cursor.execute.call_count == 1
