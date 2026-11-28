
"""Pruebas HTTP de publicaciones de foros."""

from datetime import UTC, datetime, timedelta
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from psycopg.errors import SerializationFailure

from cafeterias_api.dependencies import (
    crear_servicio_publicaciones_foro,
)
from cafeterias_api.domain.excepciones import (
    ClasificacionCampusInvalida,
    ForoNoEncontrado,
    PermisoDenegado,
    PreguntaNoEncontrada,
    UsuarioForoNoEncontrado,
)
from cafeterias_api.domain.foros import PreguntaForo, RespuestaForo
from cafeterias_api.main import app
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.publicaciones_foro import (
    ServicioPublicacionesForo,
)

CLAVE = "clave-exclusivamente-para-pruebas-foros-12345678"
USUARIO = UUID("30000000-0000-4000-8000-000000000101")
FORO = UUID("40000000-0000-4000-8000-000000000101")
PREGUNTA = UUID("50000000-0000-4000-8000-000000000101")
RESPUESTA = UUID("60000000-0000-4000-8000-000000000101")


def cabeceras() -> dict[str, str]:
    ahora = datetime.now(UTC)

    token = jwt.encode(
        {
            "sub": str(USUARIO),
            "iss": EMISOR,
            "aud": AUDIENCIA,
            "iat": ahora,
            "exp": ahora + timedelta(minutes=5),
        },
        CLAVE,
        algorithm="HS256",
    )

    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def entorno(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("CAFETERIAS_JWT_SECRET", CLAVE)

    repositorio = Mock()
    repositorio.crear_pregunta.return_value = PreguntaForo(
        id_pregunta=PREGUNTA,
        id_foro=FORO,
        id_usuario=USUARIO,
        autor="Usuario DEMO",
        id_campus=1,
        contenido="Pregunta de prueba",
        fecha_creacion=datetime.now(UTC),
    )
    repositorio.crear_respuesta.return_value = RespuestaForo(
        id_respuesta=RESPUESTA,
        id_pregunta=PREGUNTA,
        id_usuario=USUARIO,
        autor="Gestor DEMO",
        contenido="Respuesta de prueba",
        fecha_creacion=datetime.now(UTC),
    )

    app.dependency_overrides[
        crear_servicio_publicaciones_foro
    ] = lambda: ServicioPublicacionesForo(repositorio)

    try:
        yield TestClient(app), repositorio
    finally:
        app.dependency_overrides.pop(
            crear_servicio_publicaciones_foro,
            None,
        )


def test_crear_pregunta_autenticada(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        f"/api/v1/foros/{FORO}/preguntas",
        json={
            "contenido": "  Pregunta de prueba  ",
            "id_campus": 1,
        },
        headers=cabeceras(),
    )

    assert respuesta.status_code == 201
    assert respuesta.json()["id_pregunta"] == str(PREGUNTA)
    assert respuesta.json()["autor"] == "Usuario DEMO"

    repositorio.crear_pregunta.assert_called_once_with(
        id_usuario=USUARIO,
        id_foro=FORO,
        contenido="Pregunta de prueba",
        id_campus=1,
    )


def test_rechazar_pregunta_sin_jwt(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        f"/api/v1/foros/{FORO}/preguntas",
        json={"contenido": "Pregunta de prueba"},
    )

    assert respuesta.status_code == 401
    repositorio.crear_pregunta.assert_not_called()


def test_rechazar_jwt_invalido(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        f"/api/v1/foros/{FORO}/preguntas",
        json={"contenido": "Pregunta"},
        headers={"Authorization": "Bearer invalido"},
    )

    assert respuesta.status_code == 401
    repositorio.crear_pregunta.assert_not_called()


@pytest.mark.parametrize(
    "contenido",
    ["   ", "x" * 2001, "\x00", 123],
)
def test_rechazar_contenido_invalido(entorno, contenido) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        f"/api/v1/foros/{FORO}/preguntas",
        json={"contenido": contenido},
        headers=cabeceras(),
    )

    assert respuesta.status_code == 422
    repositorio.crear_pregunta.assert_not_called()


def test_rechazar_campos_adicionales(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        f"/api/v1/foros/{FORO}/preguntas",
        json={
            "contenido": "Pregunta",
            "id_usuario": str(USUARIO),
        },
        headers=cabeceras(),
    )

    assert respuesta.status_code == 422
    repositorio.crear_pregunta.assert_not_called()


def test_rechazar_foro_inexistente(entorno) -> None:
    cliente, repositorio = entorno
    repositorio.crear_pregunta.side_effect = ForoNoEncontrado()

    respuesta = cliente.post(
        f"/api/v1/foros/{FORO}/preguntas",
        json={"contenido": "Pregunta"},
        headers=cabeceras(),
    )

    assert respuesta.status_code == 404


def test_rechazar_campus_en_foro_particular(entorno) -> None:
    cliente, repositorio = entorno
    repositorio.crear_pregunta.side_effect = (
        ClasificacionCampusInvalida()
    )

    respuesta = cliente.post(
        f"/api/v1/foros/{FORO}/preguntas",
        json={
            "contenido": "Pregunta",
            "id_campus": 1,
        },
        headers=cabeceras(),
    )

    assert respuesta.status_code == 422


def test_rechazar_usuario_eliminado(entorno) -> None:
    cliente, repositorio = entorno
    repositorio.crear_pregunta.side_effect = (
        UsuarioForoNoEncontrado()
    )

    respuesta = cliente.post(
        f"/api/v1/foros/{FORO}/preguntas",
        json={"contenido": "Pregunta"},
        headers=cabeceras(),
    )

    assert respuesta.status_code == 401


def test_crear_respuesta_autorizada(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        f"/api/v1/preguntas/{PREGUNTA}/respuestas",
        json={"contenido": "  Respuesta de prueba  "},
        headers=cabeceras(),
    )

    assert respuesta.status_code == 201
    assert respuesta.json()["id_respuesta"] == str(RESPUESTA)

    repositorio.crear_respuesta.assert_called_once_with(
        id_usuario=USUARIO,
        id_pregunta=PREGUNTA,
        contenido="Respuesta de prueba",
    )


def test_rechazar_respuesta_sin_jwt(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        f"/api/v1/preguntas/{PREGUNTA}/respuestas",
        json={"contenido": "Respuesta"},
    )

    assert respuesta.status_code == 401
    repositorio.crear_respuesta.assert_not_called()


def test_rechazar_respuesta_sin_permiso(entorno) -> None:
    cliente, repositorio = entorno
    repositorio.crear_respuesta.side_effect = PermisoDenegado()

    respuesta = cliente.post(
        f"/api/v1/preguntas/{PREGUNTA}/respuestas",
        json={"contenido": "Respuesta"},
        headers=cabeceras(),
    )

    assert respuesta.status_code == 403


def test_rechazar_pregunta_inexistente_al_responder(
    entorno,
) -> None:
    cliente, repositorio = entorno
    repositorio.crear_respuesta.side_effect = (
        PreguntaNoEncontrada()
    )

    respuesta = cliente.post(
        f"/api/v1/preguntas/{PREGUNTA}/respuestas",
        json={"contenido": "Respuesta"},
        headers=cabeceras(),
    )

    assert respuesta.status_code == 404


def test_error_transaccional_controlado(entorno) -> None:
    cliente, repositorio = entorno
    repositorio.crear_pregunta.side_effect = (
        SerializationFailure("conflicto interno")
    )

    respuesta = cliente.post(
        f"/api/v1/foros/{FORO}/preguntas",
        json={"contenido": "Pregunta"},
        headers=cabeceras(),
    )

    assert respuesta.status_code == 503
    assert respuesta.headers["retry-after"] == "1"
    assert "conflicto interno" not in respuesta.text


def test_publicaciones_en_openapi(entorno) -> None:
    cliente, _ = entorno
    rutas = cliente.get("/openapi.json").json()["paths"]

    assert "post" in rutas["/api/v1/foros/{id_foro}/preguntas"]
    assert "post" in rutas[
        "/api/v1/preguntas/{id_pregunta}/respuestas"
    ]
