
"""Pruebas HTTP de consulta de foros."""

from datetime import UTC, datetime
from unittest.mock import Mock
from uuid import UUID

import pytest
from fastapi.testclient import TestClient

from cafeterias_api.dependencies import crear_servicio_foros
from cafeterias_api.domain.excepciones import (
    ClasificacionCampusInvalida,
    ForoNoEncontrado,
    PreguntaNoEncontrada,
)
from cafeterias_api.domain.foros import (
    ForoResumen,
    PreguntaForo,
    RespuestaForo,
)
from cafeterias_api.main import app
from cafeterias_api.services.foros import ServicioForos

FORO = UUID("10000000-0000-4000-8000-000000000001")
PREGUNTA = UUID("20000000-0000-4000-8000-000000000001")
RESPUESTA = UUID("30000000-0000-4000-8000-000000000001")
USUARIO = UUID("40000000-0000-4000-8000-000000000001")


@pytest.fixture
def entorno():
    repositorio = Mock()

    repositorio.listar_foros.return_value = [
        ForoResumen(
            id_foro=FORO,
            id_establecimiento=None,
            nombre_establecimiento=None,
            id_campus=None,
        ),
    ]

    repositorio.listar_preguntas.return_value = [
        PreguntaForo(
            id_pregunta=PREGUNTA,
            id_foro=FORO,
            id_usuario=USUARIO,
            autor="Usuario DEMO",
            id_campus=1,
            contenido="¿Hay opciones vegetarianas?",
            fecha_creacion=datetime.now(UTC),
        ),
    ]

    repositorio.listar_respuestas.return_value = [
        RespuestaForo(
            id_respuesta=RESPUESTA,
            id_pregunta=PREGUNTA,
            id_usuario=USUARIO,
            autor="Gestor DEMO",
            contenido="Sí, tenemos opciones vegetarianas.",
            fecha_creacion=datetime.now(UTC),
        ),
    ]

    app.dependency_overrides[crear_servicio_foros] = (
        lambda: ServicioForos(repositorio)
    )

    try:
        yield TestClient(app), repositorio
    finally:
        app.dependency_overrides.pop(
            crear_servicio_foros,
            None,
        )


def test_listar_foros_sin_autenticacion(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.get("/api/v1/foros")

    assert respuesta.status_code == 200
    assert respuesta.json()[0]["id_foro"] == str(FORO)
    assert respuesta.json()[0]["id_establecimiento"] is None

    repositorio.listar_foros.assert_called_once_with()


def test_listar_preguntas_por_campus(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.get(
        f"/api/v1/foros/{FORO}/preguntas",
        params={"id_campus": 1},
    )

    assert respuesta.status_code == 200
    assert respuesta.json()[0]["contenido"] == (
        "¿Hay opciones vegetarianas?"
    )

    repositorio.listar_preguntas.assert_called_once_with(
        FORO,
        1,
    )


def test_listar_preguntas_sin_filtro(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.get(
        f"/api/v1/foros/{FORO}/preguntas"
    )

    assert respuesta.status_code == 200
    repositorio.listar_preguntas.assert_called_once_with(
        FORO,
        None,
    )


def test_foro_inexistente(entorno) -> None:
    cliente, repositorio = entorno
    repositorio.listar_preguntas.side_effect = (
        ForoNoEncontrado()
    )

    respuesta = cliente.get(
        f"/api/v1/foros/{FORO}/preguntas"
    )

    assert respuesta.status_code == 404


def test_filtro_invalido_para_foro_particular(entorno) -> None:
    cliente, repositorio = entorno
    repositorio.listar_preguntas.side_effect = (
        ClasificacionCampusInvalida()
    )

    respuesta = cliente.get(
        f"/api/v1/foros/{FORO}/preguntas",
        params={"id_campus": 1},
    )

    assert respuesta.status_code == 422


def test_listar_respuestas(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.get(
        f"/api/v1/preguntas/{PREGUNTA}/respuestas"
    )

    assert respuesta.status_code == 200
    assert respuesta.json()[0]["id_respuesta"] == str(
        RESPUESTA
    )

    repositorio.listar_respuestas.assert_called_once_with(
        PREGUNTA
    )


def test_pregunta_inexistente(entorno) -> None:
    cliente, repositorio = entorno
    repositorio.listar_respuestas.side_effect = (
        PreguntaNoEncontrada()
    )

    respuesta = cliente.get(
        f"/api/v1/preguntas/{PREGUNTA}/respuestas"
    )

    assert respuesta.status_code == 404


def test_uuid_invalido(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.get(
        "/api/v1/foros/uuid-invalido/preguntas"
    )

    assert respuesta.status_code == 422
    repositorio.listar_preguntas.assert_not_called()


def test_rutas_en_openapi(entorno) -> None:
    cliente, _ = entorno

    rutas = cliente.get("/openapi.json").json()["paths"]

    assert "/api/v1/foros" in rutas
    assert "/api/v1/foros/{id_foro}/preguntas" in rutas
    assert (
        "/api/v1/preguntas/{id_pregunta}/respuestas"
        in rutas
    )
