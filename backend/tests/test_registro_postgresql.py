
"""Pruebas del repositorio PostgreSQL de registro."""

from unittest.mock import MagicMock, Mock
from uuid import UUID

import pytest
from psycopg.errors import UniqueViolation
from psycopg.rows import dict_row

from cafeterias_api.repositories import registro

USUARIO = UUID("30000000-0000-4000-8000-000000000999")
DSN = "postgresql://usuario:clave@localhost:5432/base"


@pytest.fixture
def conexion_simulada(monkeypatch):
    """Preparar conexion y cursor simulados."""

    conexion = MagicMock()
    cursor = MagicMock()

    conexion.__enter__.return_value = conexion
    conexion.cursor.return_value.__enter__.return_value = cursor

    cursor.fetchone.return_value = {
        "id_usuario": USUARIO,
    }

    conectar = Mock(return_value=conexion)

    monkeypatch.setattr(
        registro.psycopg,
        "connect",
        conectar,
    )

    return conexion, cursor, conectar


def test_crear_usuario_utiliza_funcion_sql(conexion_simulada):
    conexion, cursor, conectar = conexion_simulada

    repositorio = registro.RepositorioRegistroPostgres(DSN)

    resultado = repositorio.crear_usuario(
        nombre="Usuario DEMO",
        correo="usuario@example.invalid",
        password_hash="$argon2id$hash-de-prueba",
        id_campus_origen=1,
    )

    assert resultado == USUARIO

    conectar.assert_called_once_with(
        DSN,
        row_factory=dict_row,
    )

    consulta, parametros = cursor.execute.call_args.args

    assert "public.registrar_usuario_general" in consulta
    assert "%s::varchar" in consulta
    assert "%s::text" in consulta
    assert "%s::smallint" in consulta

    assert parametros == (
        "Usuario DEMO",
        "usuario@example.invalid",
        "$argon2id$hash-de-prueba",
        1,
    )

    # No se construye SQL concatenando los datos.
    assert "usuario@example.invalid" not in consulta

    conexion.__exit__.assert_called_once()
    assert conexion.__exit__.call_args.args[0] is None


def test_permite_campus_opcional(conexion_simulada):
    _, cursor, _ = conexion_simulada

    repositorio = registro.RepositorioRegistroPostgres(DSN)

    resultado = repositorio.crear_usuario(
        nombre="Usuario sin campus",
        correo="sin.campus@example.invalid",
        password_hash="$argon2id$hash-de-prueba",
        id_campus_origen=None,
    )

    assert resultado == USUARIO

    parametros = cursor.execute.call_args.args[1]

    assert parametros[-1] is None


def test_duplicado_propagado_para_manejar_409(
    conexion_simulada,
):
    conexion, cursor, _ = conexion_simulada

    cursor.execute.side_effect = UniqueViolation(
        "correo duplicado"
    )

    repositorio = registro.RepositorioRegistroPostgres(DSN)

    with pytest.raises(UniqueViolation):
        repositorio.crear_usuario(
            nombre="Usuario",
            correo="repetido@example.invalid",
            password_hash="$argon2id$hash-de-prueba",
            id_campus_origen=1,
        )

    # El error llega al administrador de contexto.
    assert conexion.__exit__.call_args.args[0] is UniqueViolation


def test_no_devuelve_identificador_invalido(
    conexion_simulada,
):
    conexion, cursor, _ = conexion_simulada

    cursor.fetchone.return_value = None

    repositorio = registro.RepositorioRegistroPostgres(DSN)

    with pytest.raises(RuntimeError):
        repositorio.crear_usuario(
            nombre="Usuario",
            correo="usuario@example.invalid",
            password_hash="$argon2id$hash-de-prueba",
            id_campus_origen=1,
        )

    assert conexion.__exit__.call_args.args[0] is RuntimeError


def test_rechazar_conexion_vacia():
    with pytest.raises(ValueError):
        registro.RepositorioRegistroPostgres("   ")
