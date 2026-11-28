
"""Pruebas del repositorio de publicaciones de foros."""

from datetime import UTC, datetime
from unittest.mock import MagicMock
from uuid import UUID

import pytest
from psycopg import IsolationLevel

from cafeterias_api.domain.excepciones import (
    ClasificacionCampusInvalida,
    PermisoDenegado,
    PreguntaNoEncontrada,
    UsuarioForoNoEncontrado,
)
from cafeterias_api.repositories.publicaciones_foro import (
    RepositorioPublicacionesForoPostgres,
)

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
FORO = UUID("40000000-0000-4000-8000-000000000101")
PREGUNTA = UUID("50000000-0000-4000-8000-000000000101")
RESPUESTA = UUID("60000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")


def simular_conexion(monkeypatch):
    conexion = MagicMock()
    conexion.__enter__.return_value = conexion
    cursor = conexion.cursor.return_value.__enter__.return_value

    monkeypatch.setattr(
        "cafeterias_api.repositories.publicaciones_foro.psycopg.connect",
        lambda *args, **kwargs: conexion,
    )

    return conexion, cursor


def fila_pregunta():
    return {
        "id_pregunta": PREGUNTA,
        "id_foro": FORO,
        "id_usuario": USUARIO,
        "id_campus": 1,
        "contenido": "Pregunta de prueba",
        "fecha_creacion": datetime.now(UTC),
    }


def fila_respuesta():
    return {
        "id_respuesta": RESPUESTA,
        "id_pregunta": PREGUNTA,
        "id_usuario": USUARIO,
        "contenido": "Respuesta de prueba",
        "fecha_creacion": datetime.now(UTC),
    }


def test_crear_pregunta_parametrizada(monkeypatch) -> None:
    conexion, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.side_effect = [
        {"nombre": "Usuario DEMO"},
        {"id_establecimiento": None},
        fila_pregunta(),
    ]

    repositorio = RepositorioPublicacionesForoPostgres(
        "dsn-prueba"
    )

    pregunta = repositorio.crear_pregunta(
        id_usuario=USUARIO,
        id_foro=FORO,
        contenido="Pregunta de prueba",
        id_campus=1,
    )

    assert pregunta.id_pregunta == PREGUNTA
    assert pregunta.autor == "Usuario DEMO"

    llamadas = cursor.execute.call_args_list
    assert len(llamadas) == 3
    assert "INSERT INTO public.pregunta" in llamadas[2].args[0]
    assert llamadas[2].args[1] == (
        FORO, USUARIO, 1, "Pregunta de prueba"
    )
    assert conexion.isolation_level is IsolationLevel.SERIALIZABLE


def test_no_permitir_campus_en_foro_particular(
    monkeypatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.side_effect = [
        {"nombre": "Usuario DEMO"},
        {"id_establecimiento": ESTABLECIMIENTO},
    ]

    repositorio = RepositorioPublicacionesForoPostgres(
        "dsn-prueba"
    )

    with pytest.raises(ClasificacionCampusInvalida):
        repositorio.crear_pregunta(
            id_usuario=USUARIO,
            id_foro=FORO,
            contenido="Pregunta",
            id_campus=1,
        )

    assert cursor.execute.call_count == 2


def test_usuario_inexistente_no_publica(
    monkeypatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)
    cursor.fetchone.return_value = None

    repositorio = RepositorioPublicacionesForoPostgres(
        "dsn-prueba"
    )

    with pytest.raises(UsuarioForoNoEncontrado):
        repositorio.crear_pregunta(
            id_usuario=USUARIO,
            id_foro=FORO,
            contenido="Pregunta",
            id_campus=None,
        )

    assert cursor.execute.call_count == 1


def test_responder_foro_general_exige_admin_general(
    monkeypatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.side_effect = [
        {"nombre": "Administrador DEMO"},
        {"id_establecimiento": None},
        {"permitido": True},
        fila_respuesta(),
    ]

    repositorio = RepositorioPublicacionesForoPostgres(
        "dsn-prueba"
    )

    resultado = repositorio.crear_respuesta(
        id_usuario=USUARIO,
        id_pregunta=PREGUNTA,
        contenido="Respuesta de prueba",
    )

    assert resultado.id_respuesta == RESPUESTA

    llamadas = cursor.execute.call_args_list
    assert len(llamadas) == 4
    assert "id_rol = 3" in llamadas[2].args[0]
    assert llamadas[2].args[1] == (USUARIO,)
    assert "INSERT INTO public.respuesta" in llamadas[3].args[0]


def test_rechazar_gestor_no_asignado(
    monkeypatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.side_effect = [
        {"nombre": "Gestor DEMO"},
        {"id_establecimiento": ESTABLECIMIENTO},
        {"permitido": False},
    ]

    repositorio = RepositorioPublicacionesForoPostgres(
        "dsn-prueba"
    )

    with pytest.raises(PermisoDenegado):
        repositorio.crear_respuesta(
            id_usuario=USUARIO,
            id_pregunta=PREGUNTA,
            contenido="Respuesta",
        )

    llamadas = cursor.execute.call_args_list

    assert len(llamadas) == 3
    assert llamadas[2].args[1] == (
        ESTABLECIMIENTO, USUARIO
    )


def test_pregunta_inexistente_no_se_responde(
    monkeypatch,
) -> None:
    _, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.side_effect = [
        {"nombre": "Usuario DEMO"},
        None,
    ]

    repositorio = RepositorioPublicacionesForoPostgres(
        "dsn-prueba"
    )

    with pytest.raises(PreguntaNoEncontrada):
        repositorio.crear_respuesta(
            id_usuario=USUARIO,
            id_pregunta=PREGUNTA,
            contenido="Respuesta",
        )

    assert cursor.execute.call_count == 2


def test_error_de_insercion_revierte_transaccion(
    monkeypatch,
) -> None:
    conexion, cursor = simular_conexion(monkeypatch)

    cursor.fetchone.side_effect = [
        {"nombre": "Gestor DEMO"},
        {"id_establecimiento": ESTABLECIMIENTO},
        {"permitido": True},
    ]

    cursor.execute.side_effect = [
        None,
        None,
        None,
        RuntimeError("Fallo simulado de insercion"),
    ]

    repositorio = RepositorioPublicacionesForoPostgres(
        "dsn-prueba"
    )

    with pytest.raises(RuntimeError, match="Fallo simulado"):
        repositorio.crear_respuesta(
            id_usuario=USUARIO,
            id_pregunta=PREGUNTA,
            contenido="Respuesta",
        )

    assert conexion.__exit__.call_args.args[0] is RuntimeError
