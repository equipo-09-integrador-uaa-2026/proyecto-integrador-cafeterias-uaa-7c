
"""Pruebas del repositorio y servicio de responsables."""

from unittest.mock import MagicMock, Mock
from uuid import UUID

import pytest

from cafeterias_api.repositories import responsables
from cafeterias_api.services.responsables import ServicioResponsables

ACTOR = UUID("30000000-0000-4000-8000-000000000888")
USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID(
    "20000000-0000-4000-8000-000000000101"
)

DSN = "postgresql://usuario:clave@localhost:5432/base"

FILA = {
    "id_usuario": USUARIO,
    "nombre": "Usuario DEMO",
    "correo": "usuario@example.invalid",
}

RESPONSABLE = {
    **FILA,
    "id_establecimiento": ESTABLECIMIENTO,
}


@pytest.fixture
def sql_simulado(monkeypatch):
    conexion = MagicMock()
    cursor = MagicMock()

    conexion.__enter__.return_value = conexion
    conexion.cursor.return_value.__enter__.return_value = cursor

    conectar = Mock(return_value=conexion)

    monkeypatch.setattr(
        responsables.psycopg,
        "connect",
        conectar,
    )

    repositorio = responsables.RepositorioResponsablesPostgres(
        DSN
    )

    return repositorio, cursor, conectar


def test_buscar_usuario(sql_simulado):
    repositorio, cursor, _ = sql_simulado
    cursor.fetchone.return_value = FILA

    resultado = repositorio.buscar_usuario(
        id_actor=ACTOR,
        correo="usuario@example.invalid",
    )

    assert resultado == FILA

    consulta, parametros = cursor.execute.call_args.args

    assert "public.buscar_usuario_responsable" in consulta
    assert parametros == (ACTOR, "usuario@example.invalid")
    assert "INSERT" not in consulta.upper()


def test_listar_responsables(sql_simulado):
    repositorio, cursor, _ = sql_simulado
    cursor.fetchall.return_value = [RESPONSABLE]

    resultado = repositorio.listar_responsables(
        id_actor=ACTOR,
        id_establecimiento=ESTABLECIMIENTO,
    )

    assert resultado == [RESPONSABLE]

    consulta, parametros = cursor.execute.call_args.args

    assert "public.listar_responsables" in consulta
    assert parametros == (ACTOR, ESTABLECIMIENTO)


def test_asignar_responsable(sql_simulado):
    repositorio, cursor, _ = sql_simulado
    cursor.fetchone.return_value = RESPONSABLE

    resultado = repositorio.asignar_responsable(
        id_actor=ACTOR,
        id_usuario=USUARIO,
        id_establecimiento=ESTABLECIMIENTO,
    )

    assert resultado == RESPONSABLE

    consulta, parametros = cursor.execute.call_args.args

    assert "public.asignar_responsable" in consulta
    assert parametros == (ACTOR, USUARIO, ESTABLECIMIENTO)


def test_rechazar_respuesta_vacia_al_asignar(sql_simulado):
    repositorio, cursor, _ = sql_simulado
    cursor.fetchone.return_value = None

    with pytest.raises(RuntimeError):
        repositorio.asignar_responsable(
            id_actor=ACTOR,
            id_usuario=USUARIO,
            id_establecimiento=ESTABLECIMIENTO,
        )


def test_revocar_responsable(sql_simulado):
    repositorio, cursor, _ = sql_simulado
    cursor.fetchone.return_value = {"revocado": True}

    repositorio.revocar_responsable(
        id_actor=ACTOR,
        id_usuario=USUARIO,
        id_establecimiento=ESTABLECIMIENTO,
    )

    consulta, parametros = cursor.execute.call_args.args

    assert "public.revocar_responsable" in consulta
    assert parametros == (ACTOR, USUARIO, ESTABLECIMIENTO)


def test_rechazar_revocacion_no_confirmada(sql_simulado):
    repositorio, cursor, _ = sql_simulado
    cursor.fetchone.return_value = {"revocado": False}

    with pytest.raises(RuntimeError):
        repositorio.revocar_responsable(
            id_actor=ACTOR,
            id_usuario=USUARIO,
            id_establecimiento=ESTABLECIMIENTO,
        )


def test_rechazar_dsn_vacio():
    with pytest.raises(ValueError):
        responsables.RepositorioResponsablesPostgres("   ")


def test_servicio_normaliza_correo():
    repositorio = Mock()
    repositorio.buscar_usuario.return_value = FILA

    servicio = ServicioResponsables(repositorio)

    resultado = servicio.buscar_usuario(
        id_actor=ACTOR,
        correo=" USUARIO@EXAMPLE.INVALID ",
    )

    assert resultado == FILA

    repositorio.buscar_usuario.assert_called_once_with(
        id_actor=ACTOR,
        correo="usuario@example.invalid",
    )
